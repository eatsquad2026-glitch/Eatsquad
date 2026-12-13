import { NextRequest } from 'next/server';
import { OrderStatus, PaymentStatus, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);

    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

    const [todaySales, monthSales, codPending, codCollected, branchSales] = await Promise.all([
      prisma.order.aggregate({
        where: { status: OrderStatus.DELIVERED, placedAt: { gte: startOfToday } },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: { status: OrderStatus.DELIVERED, placedAt: { gte: startOfMonth } },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: {
          status: { notIn: [OrderStatus.REJECTED, OrderStatus.CANCELLED] },
          paymentStatus: PaymentStatus.PENDING,
        },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.aggregate({
        where: { paymentStatus: PaymentStatus.COLLECTED },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      prisma.order.groupBy({
        by: ['branchId'],
        where: { status: OrderStatus.DELIVERED },
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
    ]);

    const branches = await prisma.branch.findMany({ select: { id: true, name: true } });
    const branchMap = new Map(branches.map((b) => [b.id, b.name]));

    return ok({
      daily: {
        orders: todaySales._count.id,
        revenue: todaySales._sum.totalAmount ?? 0,
      },
      monthly: {
        orders: monthSales._count.id,
        revenue: monthSales._sum.totalAmount ?? 0,
      },
      cod: {
        pendingAmount: codPending._sum.totalAmount ?? 0,
        pendingCount: codPending._count.id,
        collectedAmount: codCollected._sum.totalAmount ?? 0,
        collectedCount: codCollected._count.id,
      },
      branchBreakdown: branchSales.map((row) => ({
        branchId: row.branchId,
        branchName: branchMap.get(row.branchId) ?? 'Unknown',
        orders: row._count.id,
        revenue: row._sum.totalAmount ?? 0,
      })),
    });
  } catch (err) {
    return handleApiError(err);
  }
}
