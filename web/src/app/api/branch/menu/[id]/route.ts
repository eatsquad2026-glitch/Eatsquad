import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, notFound, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';
import { resolveCategoryIdByName } from '@/lib/categories';

const updateItemSchema = z.object({
  categoryId: z.string().min(1).optional().nullable(),
  categoryName: z.string().max(60).optional().nullable(),
  name: z.string().min(2).max(120).optional(),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  price: z.number().int().min(1).max(100000).optional(),
  isVeg: z.boolean().optional(),
  isAvailable: z.boolean().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    const user = await requireBranchAdmin(req);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateItemSchema.parse(body);

    const existing = await prisma.menuItem.findFirst({
      where: { id, branchId: user.branchId },
    });
    if (!existing) return notFound('Menu item not found in your branch');

    let resolvedCategoryId = data.categoryId;
    if (data.categoryName !== undefined) {
      resolvedCategoryId = await resolveCategoryIdByName(
        user.branchId,
        data.categoryName
      );
    }

    const item = await prisma.menuItem.update({
      where: { id },
      data: {
        categoryId: resolvedCategoryId,
        name: data.name?.trim(),
        description: data.description === undefined ? undefined : data.description?.trim() ?? null,
        imageUrl: data.imageUrl === undefined ? undefined : data.imageUrl || null,
        price: data.price,
        isVeg: data.isVeg,
        isAvailable: data.isAvailable,
      },
      include: { category: { select: { id: true, name: true } } },
    });

    return ok({ item });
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

    const existing = await prisma.menuItem.findFirst({
      where: { id, branchId: user.branchId },
    });
    if (!existing) return notFound('Menu item not found in your branch');

    await prisma.menuItem.update({
      where: { id },
      data: { isActive: false, isAvailable: false },
    });
    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
