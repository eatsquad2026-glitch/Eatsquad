import { NextRequest } from 'next/server';
import { OrderStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const { searchParams } = new URL(req.url);
    const status = searchParams.get('status') as OrderStatus | null;

    const orders = await prisma.order.findMany({
      where: {
        branchId: user.branchId,
        ...(status ? { status } : {}),
      },
      include: {
        branch: { select: { id: true, name: true, phone: true, whatsappNumber: true } },
        customer: { select: { id: true, name: true, phone: true } },
        items: true,
      },
      orderBy: { placedAt: 'desc' },
      take: 100,
    });

    return ok({ orders });
  } catch (err) {
    return handleApiError(err);
  }
}
