import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';
import { resolveCategoryIdByName } from '@/lib/categories';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { searchParams } = new URL(req.url);
    const branchId = searchParams.get('branchId');

    const items = await prisma.menuItem.findMany({
      where: branchId ? { branchId } : {},
      include: {
        branch: { select: { id: true, name: true } },
        category: { select: { id: true, name: true } },
      },
      orderBy: [{ branchId: 'asc' }, { name: 'asc' }],
    });
    return ok({ items });
  } catch (err) {
    return handleApiError(err);
  }
}

const menuItemSchema = z.object({
  branchId: z.string().min(1),
  categoryId: z.string().min(1).optional().nullable(),
  categoryName: z.string().max(60).optional().nullable(),
  name: z.string().min(2).max(120),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  price: z.number().int().min(1).max(100000),
  isVeg: z.boolean().default(true),
  isAvailable: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = menuItemSchema.parse(body);

    const resolvedCategoryId =
      data.categoryId !== undefined && data.categoryId !== null
        ? data.categoryId
        : data.categoryName !== undefined
          ? await resolveCategoryIdByName(data.branchId, data.categoryName)
          : null;

    const item = await prisma.menuItem.create({
      data: {
        branchId: data.branchId,
        categoryId: resolvedCategoryId,
        name: data.name.trim(),
        description: data.description?.trim() ?? null,
        imageUrl: data.imageUrl || null,
        price: data.price,
        isVeg: data.isVeg,
        isAvailable: data.isAvailable,
      },
      include: {
        branch: { select: { id: true, name: true } },
        category: { select: { id: true, name: true } },
      },
    });
    return created({ item });
  } catch (err) {
    return handleApiError(err);
  }
}
