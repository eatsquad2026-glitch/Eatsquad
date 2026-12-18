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
    const vegFilter = searchParams.get('veg'); // 'true' | 'false' | null
    const categoryId = searchParams.get('categoryId');

    const branch = await prisma.branch.findFirst({
      where: { id: branchId, isServiceActive: true },
      include: { city: true },
    });

    if (!branch) {
      return notFound('Restaurant branch not found');
    }

    const categories = await prisma.category.findMany({
      where: {
        isActive: true,
        OR: [{ branchId }, { branchId: null }],
      },
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
    });

    const menuItems = await prisma.menuItem.findMany({
      where: {
        branchId,
        isActive: true,
        ...(categoryId ? { categoryId } : {}),
        ...(vegFilter === 'true' ? { isVeg: true } : vegFilter === 'false' ? { isVeg: false } : {}),
        ...(search
          ? {
              OR: [
                { name: { contains: search, mode: 'insensitive' } },
                { description: { contains: search, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      include: { category: { select: { id: true, name: true } } },
      orderBy: [{ isAvailable: 'desc' }, { name: 'asc' }],
    });

    return ok({
      branch: {
        ...branch,
        isOpen: isBranchCurrentlyOpen({
          isOpen: branch.isOpen,
          isServiceActive: branch.isServiceActive,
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
