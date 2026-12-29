import { prisma } from '@/lib/prisma';

export const STANDARD_FOOD_CATEGORIES = [
  'Biryani',
  'Starters',
  'Parotta',
  'Rice & Noodles',
  'Gravy',
  'Seafood',
  'Sweets',
  'Sandwich',
  'Meals',
  'Drinks & Sweet',
  'Specials',
] as const;

/**
 * Finds or creates (or reactivates) a Category row for a branch by name (case-insensitive).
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
    select: { id: true, isActive: true },
  });

  if (existing) {
    if (!existing.isActive) {
      await prisma.category.update({
        where: { id: existing.id },
        data: { isActive: true, name: trimmed },
      });
    }
    return existing.id;
  }

  const stdIdx = STANDARD_FOOD_CATEGORIES.findIndex(
    (c) => c.toLowerCase() === trimmed.toLowerCase()
  );

  const created = await prisma.category.create({
    data: {
      branchId,
      name: trimmed,
      sortOrder: stdIdx >= 0 ? stdIdx : 50,
      isActive: true,
    },
    select: { id: true },
  });
  return created.id;
}
