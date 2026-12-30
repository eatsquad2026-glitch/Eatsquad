import { NextRequest } from 'next/server';
import { OrderStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';
import { sendWhatsAppOrderStatusUpdate } from '@/lib/whatsapp';

export async function POST(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const user = await requireAuth(req);
    const { id } = await context.params;

    const order = await prisma.order.findFirst({
      where: { id, customerId: user.id },
    });

    if (!order) {
      return notFound('Order not found');
    }

    if (order.status !== OrderStatus.PLACED) {
      return badRequest('Order can only be cancelled before it is confirmed');
    }

    const updated = await prisma.order.update({
      where: { id: order.id },
      data: {
        status: OrderStatus.CANCELLED,
        cancelledAt: new Date(),
        cancelReason: 'Cancelled by customer before confirmation',
      },
      include: {
        branch: { select: { name: true } },
      },
    });

    try {
      const notifyPhone = user.phone?.trim() || updated.contactPhone;
      if (notifyPhone) {
        await sendWhatsAppOrderStatusUpdate({
          to: notifyPhone,
          customerName: user.name || 'Customer',
          orderCode: updated.orderCode,
          branchName: updated.branch?.name || 'EatSquad',
          statusLabel: 'Cancelled',
          totalAmount: 0,
          note: 'Cancelled at your request before restaurant confirmation.',
        });
      }
    } catch (waErr) {
      console.error('Customer cancel WhatsApp update skipped:', waErr);
    }

    return ok({ order: updated });
  } catch (err) {
    return handleApiError(err);
  }
}
