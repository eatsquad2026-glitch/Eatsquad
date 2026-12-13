import { NextRequest } from 'next/server';
import { OrderStatus, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);

    const [
      totalOrders,
      totalBranches,
      totalCustomers,
      deliveredSales,
      recentOrders,
      branchSalesRaw,
    ] = await Promise.all([
      prisma.order.count(),
      prisma.branch.count({ where: { isServiceActive: true } }),
      prisma.user.count({ where: { role: UserRole.CUSTOMER, deletedAt: null } }),
      prisma.order.aggregate({
        where: { status: OrderStatus.DELIVERED },
        _sum: { totalAmount: true },
      }),
      prisma.order.findMany({
        take: 10,
        orderBy: { placedAt: 'desc' },
        include: {
          branch: { select: { id: true, name: true } },
          customer: { select: { id: true, name: true, email: true, phone: true } },
          items: true,
        },
      }),
      prisma.order.groupBy({
        by: ['branchId'],
        where: { status: { notIn: [OrderStatus.REJECTED, OrderStatus.CANCELLED] } },
        _count: { id: true },
        _sum: { totalAmount: true },
      }),
    ]);

    const branches = await prisma.branch.findMany({
      select: { id: true, name: true },
    });
    const branchMap = new Map(branches.map((b) => [b.id, b.name]));

    const branchOverview = branchSalesRaw.map((row) => ({
      branchId: row.branchId,
      branchName: branchMap.get(row.branchId) ?? 'Unknown Branch',
      orderCount: row._count.id,
      totalSales: row._sum.totalAmount ?? 0,
    }));

    return ok({
      stats: {
        orders: totalOrders,
        branches: totalBranches,
        customers: totalCustomers,
        totalSales: deliveredSales._sum.totalAmount ?? 0,
      },
      recentOrders,
      branchOverview,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
