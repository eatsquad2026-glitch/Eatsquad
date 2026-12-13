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

    const category = await prisma.category.update({
      where: { id },
      data: {
        name: data.name?.trim(),
        branchId: data.branchId === undefined ? undefined : data.branchId || null,
        sortOrder: data.sortOrder,
        isActive: data.isActive,
      },
      include: { branch: { select: { id: true, name: true } } },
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

    const existing = await prisma.category.findUnique({
      where: { id },
      include: { _count: { select: { menuItems: { where: { isActive: true } } } } },
    });
    if (!existing) return notFound('Category not found');

    if (existing._count.menuItems > 0) {
      return badRequest(
        'Cannot delete category while it still has active food items. Delete or reassign those items first.'
      );
    }

    const totalItemsEver = await prisma.menuItem.count({ where: { categoryId: id } });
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
