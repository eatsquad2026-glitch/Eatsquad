import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { ok, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const user = await requireAuth(req);
    const { id } = await context.params;

    const order = await prisma.order.findFirst({
      where: { id, customerId: user.id },
      include: {
        branch: { select: { id: true, name: true, phone: true, address: true, imageUrl: true } },
        city: { select: { id: true, name: true } },
        items: true,
      },
    });

    if (!order) {
      return notFound('Order not found');
    }

    return ok({ order });
  } catch (err) {
    return handleApiError(err);
  }
}
