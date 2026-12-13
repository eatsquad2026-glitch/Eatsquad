import { NextRequest } from 'next/server';
import { OrderStatus, PaymentStatus } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const branchId = user.branchId;

    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

    const [daily, monthly, codPending, codCollected] = await Promise.all([
      prisma.order.aggregate({
        where: { branchId, status: OrderStatus.DELIVERED, placedAt: { gte: startOfToday } },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: { branchId, status: OrderStatus.DELIVERED, placedAt: { gte: startOfMonth } },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: {
          branchId,
          status: { notIn: [OrderStatus.REJECTED, OrderStatus.CANCELLED] },
          paymentStatus: PaymentStatus.PENDING,
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: { branchId, paymentStatus: PaymentStatus.COLLECTED },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
    ]);

    return ok({
      daily: { orders: daily._count.id, revenue: daily._sum.totalAmount ?? 0 },
      monthly: { orders: monthly._count.id, revenue: monthly._sum.totalAmount ?? 0 },
      cod: {
        pendingAmount: codPending._sum.totalAmount ?? 0,
        pendingCount: codPending._count.id,
        collectedAmount: codCollected._sum.totalAmount ?? 0,
        collectedCount: codCollected._count.id,
      },
    });
  } catch (err) {
    return handleApiError(err);
  }
}
