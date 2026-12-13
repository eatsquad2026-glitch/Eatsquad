import { NextRequest } from 'next/server';
import { OrderStatus } from '@prisma/client';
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

    const [
      branch,
      totalOrders,
      todayOrders,
      newOrders,
      pendingOrders,
      completedOrders,
      cancelledOrders,
      dailySales,
      monthlySales,
      recentOrders,
    ] = await Promise.all([
      prisma.branch.findUnique({
        where: { id: branchId },
        include: { city: { select: { id: true, name: true } } },
      }),
      prisma.order.count({ where: { branchId } }),
      prisma.order.count({ where: { branchId, placedAt: { gte: startOfToday } } }),
      prisma.order.count({ where: { branchId, status: OrderStatus.PLACED } }),
      prisma.order.count({
        where: {
          branchId,
          status: {
            in: [
              OrderStatus.PLACED,
              OrderStatus.CONFIRMED,
              OrderStatus.PREPARING,
              OrderStatus.READY_FOR_DELIVERY,
              OrderStatus.OUT_FOR_DELIVERY,
            ],
          },
        },
      }),
      prisma.order.count({ where: { branchId, status: OrderStatus.DELIVERED } }),
      prisma.order.count({
        where: { branchId, status: { in: [OrderStatus.CANCELLED, OrderStatus.REJECTED] } },
      }),
      prisma.order.aggregate({
        where: { branchId, status: OrderStatus.DELIVERED, placedAt: { gte: startOfToday } },
        _sum: { totalAmount: true },
      }),
      prisma.order.aggregate({
        where: { branchId, status: OrderStatus.DELIVERED, placedAt: { gte: startOfMonth } },
        _sum: { totalAmount: true },
      }),
      prisma.order.findMany({
        where: { branchId },
        take: 10,
        orderBy: { placedAt: 'desc' },
        include: {
          customer: { select: { id: true, name: true, phone: true } },
          items: true,
        },
      }),
    ]);

    return ok({
      branch,
      stats: {
        totalOrders,
        todayOrders,
        newOrders,
        pendingOrders,
        completedOrders,
        cancelledOrders,
        dailySales: dailySales._sum.totalAmount ?? 0,
        monthlySales: monthlySales._sum.totalAmount ?? 0,
      },
      recentOrders,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
