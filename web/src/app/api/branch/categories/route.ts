import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const categories = await prisma.category.findMany({
      where: {
        isActive: true,
        OR: [{ branchId: user.branchId }, { branchId: null }],
      },
      include: {
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }, { name: 'asc' }],
    });
    return ok({ categories });
  } catch (err) {
    return handleApiError(err);
  }
}

const categorySchema = z.object({
  name: z.string().min(2).max(80),
  sortOrder: z.number().int().optional(),
});

export async function POST(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const body = await req.json();
    const data = categorySchema.parse(body);
    const trimmed = data.name.trim();

    const existing = await prisma.category.findFirst({
      where: {
        branchId: user.branchId,
        name: { equals: trimmed, mode: 'insensitive' },
      },
      include: {
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });

    if (existing) {
      if (!existing.isActive) {
        const reactivated = await prisma.category.update({
          where: { id: existing.id },
          data: { isActive: true, name: trimmed },
          include: {
            _count: { select: { menuItems: { where: { isActive: true } } } },
          },
        });
        return ok({ category: reactivated });
      }
      return ok({ category: existing });
    }

    const category = await prisma.category.create({
      data: {
        branchId: user.branchId,
        name: trimmed,
        sortOrder: data.sortOrder ?? 50,
        isActive: true,
      },
      include: {
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });
    return created({ category });
  } catch (err) {
    return handleApiError(err);
  }
}
