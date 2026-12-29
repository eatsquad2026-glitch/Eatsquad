import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { searchParams } = new URL(req.url);
    const branchId = searchParams.get('branchId');

    const categories = await prisma.category.findMany({
      where: {
        isActive: true,
        ...(branchId ? { OR: [{ branchId }, { branchId: null }] } : {}),
      },
      include: {
        branch: { select: { id: true, name: true } },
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
  branchId: z.string().optional().nullable(),
  name: z.string().min(2).max(80),
  sortOrder: z.number().int().optional(),
  isActive: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = categorySchema.parse(body);
    const trimmed = data.name.trim();
    const targetBranchId = data.branchId || null;

    const existing = await prisma.category.findFirst({
      where: {
        branchId: targetBranchId,
        name: { equals: trimmed, mode: 'insensitive' },
      },
      include: {
        branch: { select: { id: true, name: true } },
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });

    if (existing) {
      if (!existing.isActive) {
        const reactivated = await prisma.category.update({
          where: { id: existing.id },
          data: { isActive: true, name: trimmed },
          include: {
            branch: { select: { id: true, name: true } },
            _count: { select: { menuItems: { where: { isActive: true } } } },
          },
        });
        return ok({ category: reactivated });
      }
      return ok({ category: existing });
    }

    const category = await prisma.category.create({
      data: {
        branchId: targetBranchId,
        name: trimmed,
        sortOrder: data.sortOrder ?? 50,
        isActive: data.isActive,
      },
      include: {
        branch: { select: { id: true, name: true } },
        _count: { select: { menuItems: { where: { isActive: true } } } },
      },
    });
    return created({ category });
  } catch (err) {
    return handleApiError(err);
  }
}
