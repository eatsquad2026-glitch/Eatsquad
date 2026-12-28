import { prisma } from '@/lib/prisma';

export const STANDARD_FOOD_CATEGORIES = [
  'Biryani',
  'Starters',
  'Parotta',
  'Rice & Noodles',
  'Gravy',
  'Seafood',
  'Drinks & Sweet',
  'Specials',
] as const;

/**
 * Finds or creates a Category row for a branch by name (case-insensitive).
 * Returns null if categoryName is empty/whitespace.
 */
export async function resolveCategoryIdByName(
  branchId: string,
  categoryName?: string | null
): Promise<string | null> {
  const trimmed = categoryName?.trim();
  if (!trimmed) return null;

  const existing = await prisma.category.findFirst({
    where: {
      branchId,
      name: { equals: trimmed, mode: 'insensitive' },
    },
    select: { id: true },
  });
  if (existing) return existing.id;

  const created = await prisma.category.create({
    data: {
      branchId,
      name: trimmed,
      sortOrder: Math.max(
        0,
        STANDARD_FOOD_CATEGORIES.findIndex(
          (c) => c.toLowerCase() === trimmed.toLowerCase()
        )
      ),
      isActive: true,
    },
    select: { id: true },
  });
  return created.id;
}
