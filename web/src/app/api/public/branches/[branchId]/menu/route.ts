import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { ok, notFound, handleApiError } from '@/lib/api-response';
import { isBranchCurrentlyOpen } from '@/lib/geo';

export async function GET(
  req: NextRequest,
  context: { params: Promise<{ branchId: string }> }
) {
  try {
    const { branchId } = await context.params;
    const { searchParams } = new URL(req.url);
    const search = searchParams.get('search')?.trim();
    const vegFilter = searchParams.get('veg');
    const categoryId = searchParams.get('categoryId');

    const [branch, categories, menuItems] = await Promise.all([
      prisma.branch.findFirst({
        where: { id: branchId, isServiceActive: true },
        include: { city: true },
      }),
      prisma.category.findMany({
        where: {
          isActive: true,
          OR: [{ branchId }, { branchId: null }],
        },
        select: {
          id: true,
          name: true,
          sortOrder: true,
        },
        orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }, { name: 'asc' }],
      }),
      prisma.menuItem.findMany({
        where: {
          branchId,
          isActive: true,
          ...(categoryId ? { categoryId } : {}),
          ...(vegFilter === 'true'
            ? { isVeg: true }
            : vegFilter === 'false'
              ? { isVeg: false }
              : {}),
          ...(search
            ? {
                OR: [
                  { name: { contains: search, mode: 'insensitive' } },
                  { description: { contains: search, mode: 'insensitive' } },
                ],
              }
            : {}),
        },
        select: {
          id: true,
          branchId: true,
          categoryId: true,
          category: { select: { id: true, name: true } },
          name: true,
          description: true,
          imageUrl: true,
          price: true,
          isVeg: true,
          isAvailable: true,
        },
        orderBy: [{ isAvailable: 'desc' }, { name: 'asc' }],
      }),
    ]);

    if (!branch) {
      return notFound('Restaurant branch not found');
    }

    return ok({
      branch: {
        ...branch,
        isOpen: isBranchCurrentlyOpen({
          isOpen: branch.isOpen,
          isServiceActive: branch.isServiceActive,
          overrideMode: branch.overrideMode,
          openingHours: branch.openingHours,
          closedDays: branch.closedDays,
        }),
      },
      categories,
      menuItems,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
