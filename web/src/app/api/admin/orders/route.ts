import { NextRequest } from 'next/server';
import { OrderStatus, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { searchParams } = new URL(req.url);
    const branchId = searchParams.get('branchId');
    const status = searchParams.get('status') as OrderStatus | null;
    const date = searchParams.get('date'); // YYYY-MM-DD

    let dateFilter = {};
    if (date) {
      const start = new Date(`${date}T00:00:00.000Z`);
      const end = new Date(`${date}T23:59:59.999Z`);
      dateFilter = { placedAt: { gte: start, lte: end } };
    }

    const orders = await prisma.order.findMany({
      where: {
        ...(branchId ? { branchId } : {}),
        ...(status ? { status } : {}),
        ...dateFilter,
      },
      include: {
        branch: { select: { id: true, name: true, phone: true, whatsappNumber: true, imageUrl: true } },
        city: { select: { id: true, name: true } },
        customer: { select: { id: true, name: true, email: true, phone: true } },
        items: {
          include: {
            menuItem: { select: { imageUrl: true } },
          },
        },
      },
      orderBy: { placedAt: 'desc' },
      take: 100,
    });

    return ok({ orders });
  } catch (err) {
    return handleApiError(err);
  }
}
