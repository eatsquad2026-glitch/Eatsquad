import { NextRequest } from 'next/server';
import { z } from 'zod';
import { OrderStatus, PaymentStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';
import { canTransitionOrder, getStatusTimestampUpdate } from '@/lib/order-helpers';

const branchOrderUpdateSchema = z.object({
  status: z.nativeEnum(OrderStatus).optional(),
  paymentStatus: z.nativeEnum(PaymentStatus).optional(),
  reason: z.string().max(250).optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const user = await requireBranchAdmin(req);
    const { id } = await context.params;
    const body = await req.json();
    const data = branchOrderUpdateSchema.parse(body);

    const order = await prisma.order.findFirst({
      where: { id, branchId: user.branchId },
    });
    if (!order) return notFound('Order not found for your branch');

    const updateData: Record<string, unknown> = {};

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
      where: { id: order.id },
      data: updateData,
      include: {
        customer: { select: { id: true, name: true, phone: true } },
        items: true,
      },
    });

    return ok({ order: updated });
  } catch (err) {
    return handleApiError(err);
  }
}
