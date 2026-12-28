import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';
import { resolveCategoryIdByName } from '@/lib/categories';

export async function GET(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const items = await prisma.menuItem.findMany({
      where: { branchId: user.branchId, isActive: true },
      include: { category: { select: { id: true, name: true } } },
      orderBy: [{ name: 'asc' }],
    });
    return ok({ items });
  } catch (err) {
    return handleApiError(err);
  }
}

const createItemSchema = z.object({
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
    const user = await requireBranchAdmin(req);
    const body = await req.json();
    const data = createItemSchema.parse(body);

    const resolvedCategoryId =
      data.categoryId !== undefined && data.categoryId !== null
        ? data.categoryId
        : data.categoryName !== undefined
          ? await resolveCategoryIdByName(user.branchId, data.categoryName)
          : null;

    const item = await prisma.menuItem.create({
      data: {
        branchId: user.branchId,
        categoryId: resolvedCategoryId,
        name: data.name.trim(),
        description: data.description?.trim() ?? null,
        imageUrl: data.imageUrl || null,
        price: data.price,
        isVeg: data.isVeg,
        isAvailable: data.isAvailable,
      },
      include: { category: { select: { id: true, name: true } } },
    });
    return created({ item });
  } catch (err) {
    return handleApiError(err);
  }
}
