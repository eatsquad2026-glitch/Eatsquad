import { NextRequest } from 'next/server';
import { z } from 'zod';
import { OrderStatus, PaymentStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';
import { canTransitionOrder, getStatusTimestampUpdate } from '@/lib/order-helpers';
import {
  buildStatusMilestoneNotification,
  sendWhatsAppOrderStatusUpdate,
} from '@/lib/whatsapp';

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
        branch: { select: { id: true, name: true } },
        customer: { select: { id: true, name: true, phone: true } },
        items: true,
      },
    });

    try {
      const notifyPhone =
        updated.customer?.phone?.trim() || updated.contactPhone;
      const statusChanged = Boolean(data.status && data.status !== order.status);

      if (notifyPhone && statusChanged && data.status) {
        const milestone = buildStatusMilestoneNotification({
          nextStatus: data.status,
          paymentStatus: updated.paymentStatus,
          reason: data.reason ?? updated.rejectReason ?? updated.cancelReason,
        });
        if (milestone) {
          await sendWhatsAppOrderStatusUpdate({
            to: notifyPhone,
            customerName: updated.customer?.name || 'Customer',
            orderCode: updated.orderCode,
            branchName: updated.branch?.name || 'EatSquad',
            statusLabel: milestone.statusLabel,
            totalAmount: milestone.zeroOutTotal ? 0 : updated.totalAmount,
            note: milestone.note,
          });
        }
      }
    } catch (waErr) {
      console.error('Branch order WhatsApp update skipped:', waErr);
    }

    return ok({ order: updated });
  } catch (err) {
    return handleApiError(err);
  }
}
