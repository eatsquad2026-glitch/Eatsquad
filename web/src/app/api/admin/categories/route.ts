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
      include: { branch: { select: { id: true, name: true } } },
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
    });
    return ok({ categories });
  } catch (err) {
    return handleApiError(err);
  }
}

const categorySchema = z.object({
  branchId: z.string().optional().nullable(),
  name: z.string().min(2).max(80),
  sortOrder: z.number().int().default(0),
  isActive: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = categorySchema.parse(body);

    const category = await prisma.category.create({
      data: {
        branchId: data.branchId || null,
        name: data.name.trim(),
        sortOrder: data.sortOrder,
        isActive: data.isActive,
      },
    });
    return created({ category });
  } catch (err) {
    return handleApiError(err);
  }
}
