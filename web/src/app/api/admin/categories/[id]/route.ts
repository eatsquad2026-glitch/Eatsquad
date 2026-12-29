import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const updateCategorySchema = z.object({
  name: z.string().min(2).max(80).optional(),
  branchId: z.string().optional().nullable(),
  sortOrder: z.number().int().optional(),
  isActive: z.boolean().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateCategorySchema.parse(body);

    const existing = await prisma.category.findUnique({ where: { id } });
    if (!existing) return notFound('Category not found');

    const nextName = data.name?.trim();
    const nextBranchId =
      data.branchId === undefined ? existing.branchId : data.branchId || null;

    if (nextName) {
      const duplicate = await prisma.category.findFirst({
        where: {
          id: { not: id },
          branchId: nextBranchId,
          isActive: true,
          name: { equals: nextName, mode: 'insensitive' },
        },
      });
      if (duplicate) {
        return badRequest(`Category "${nextName}" already exists for this hotel.`);
      }
    }

    const category = await prisma.category.update({
      where: { id },
      data: {
        name: nextName,
        branchId:
          data.branchId === undefined ? undefined : data.branchId || null,
        sortOrder: data.sortOrder,
        isActive: data.isActive,
      },
      include: {
        branch: { select: { id: true, name: true } },
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });

    return ok({ category });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const { searchParams } = new URL(req.url);
    const unlinkItems = searchParams.get('unlinkItems') === 'true';

    const existing = await prisma.category.findUnique({
      where: { id },
      include: {
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });
    if (!existing) return notFound('Category not found');

    if (existing._count.menuItems > 0 && !unlinkItems) {
      return badRequest(
        'Cannot delete category while it still has active food items. Reassign those items or confirm unlinking.'
      );
    }

    if (unlinkItems) {
      await prisma.menuItem.updateMany({
        where: { categoryId: id },
        data: { categoryId: null },
      });
    }

    const totalItemsEver = await prisma.menuItem.count({
      where: { categoryId: id },
    });
    if (totalItemsEver > 0) {
      await prisma.category.update({ where: { id }, data: { isActive: false } });
    } else {
      await prisma.category.delete({ where: { id } });
    }

    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
