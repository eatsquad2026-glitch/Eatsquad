import { NextRequest } from 'next/server';
import { OrderStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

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
      return badRequest('Order can only be cancelled before branch confirmation');
    }

    const updated = await prisma.order.update({
      where: { id: order.id },
      data: {
        status: OrderStatus.CANCELLED,
        cancelledAt: new Date(),
        cancelReason: 'Cancelled by customer before confirmation',
      },
    });

    return ok({ order: updated });
  } catch (err) {
    return handleApiError(err);
  }
}
