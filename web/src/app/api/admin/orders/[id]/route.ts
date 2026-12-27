import { NextRequest } from 'next/server';
import { z } from 'zod';
import { OrderStatus, PaymentStatus, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';
import { canTransitionOrder, getStatusTimestampUpdate } from '@/lib/order-helpers';

const updateOrderSchema = z.object({
  status: z.nativeEnum(OrderStatus).optional(),
  paymentStatus: z.nativeEnum(PaymentStatus).optional(),
  reason: z.string().max(250).optional(),
  subtotal: z.number().int().min(0).max(100000).optional(),
  deliveryCharge: z.number().int().min(0).max(10000).optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateOrderSchema.parse(body);

    const order = await prisma.order.findUnique({ where: { id } });
    if (!order) return notFound('Order not found');

    const updateData: Record<string, unknown> = {};

    if (data.subtotal !== undefined || data.deliveryCharge !== undefined) {
      if (
        order.status === OrderStatus.DELIVERED ||
        order.status === OrderStatus.REJECTED ||
        order.status === OrderStatus.CANCELLED
      ) {
        return badRequest('Cannot edit pricing on a completed or cancelled order');
      }
      const nextSubtotal = data.subtotal ?? order.subtotal;
      const nextDelivery = data.deliveryCharge ?? order.deliveryCharge;
      updateData.subtotal = nextSubtotal;
      updateData.deliveryCharge = nextDelivery;
      updateData.totalAmount = nextSubtotal + nextDelivery;
    }

    if (data.status && data.status !== order.status) {
      if (!canTransitionOrder(order.status, data.status)) {
        return badRequest(`Cannot transition order from ${order.status} to ${data.status}`);
      }
      updateData.status = data.status;
      Object.assign(updateData, getStatusTimestampUpdate(data.status));
      if (data.status === OrderStatus.REJECTED && data.reason) {
        updateData.rejectReason = data.reason;
      }
      if (data.status === OrderStatus.CANCELLED && data.reason) {
        updateData.cancelReason = data.reason;
      }
    }

    if (data.paymentStatus) {
      updateData.paymentStatus = data.paymentStatus;
      updateData.cashCollectedAt =
        data.paymentStatus === PaymentStatus.COLLECTED ? new Date() : null;
    }

    const updated = await prisma.order.update({
      where: { id },
      data: updateData,
      include: {
        branch: { select: { id: true, name: true, imageUrl: true } },
        customer: { select: { id: true, name: true, phone: true } },
        items: {
          include: {
            menuItem: { select: { imageUrl: true } },
          },
        },
      },
    });

    return ok({ order: updated });
  } catch (err) {
    return handleApiError(err);
  }
}
