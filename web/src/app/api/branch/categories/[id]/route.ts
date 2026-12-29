import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

const updateBranchCategorySchema = z.object({
  name: z.string().min(2).max(80).optional(),
  sortOrder: z.number().int().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const user = await requireBranchAdmin(req);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateBranchCategorySchema.parse(body);

    const existing = await prisma.category.findFirst({
      where: { id, branchId: user.branchId },
    });
    if (!existing) {
      return notFound(
        'Branch category not found (global categories can only be edited by Main Admin)'
      );
    }

    const nextName = data.name?.trim();
    if (nextName) {
      const duplicate = await prisma.category.findFirst({
        where: {
          id: { not: id },
          branchId: user.branchId,
          isActive: true,
          name: { equals: nextName, mode: 'insensitive' },
        },
      });
      if (duplicate) {
        return badRequest(`Category "${nextName}" already exists for your hotel.`);
      }
    }

    const category = await prisma.category.update({
      where: { id },
      data: {
        name: nextName,
        sortOrder: data.sortOrder,
      },
      include: {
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
    const user = await requireBranchAdmin(req);
    const { id } = await context.params;
    const { searchParams } = new URL(req.url);
    const unlinkItems = searchParams.get('unlinkItems') === 'true';

    const existing = await prisma.category.findFirst({
      where: { id, branchId: user.branchId },
      include: {
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });
    if (!existing) {
      return notFound(
        'Branch category not found (global categories can only be deleted by Main Admin)'
      );
    }

    if (existing._count.menuItems > 0 && !unlinkItems) {
      return badRequest('Cannot delete category while it still has food items.');
    }

    if (unlinkItems) {
      await prisma.menuItem.updateMany({
        where: { categoryId: id, branchId: user.branchId },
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
