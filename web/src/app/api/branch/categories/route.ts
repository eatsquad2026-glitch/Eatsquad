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
      orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
    });
    return ok({ categories });
  } catch (err) {
    return handleApiError(err);
  }
}

const categorySchema = z.object({
  name: z.string().min(2).max(80),
  sortOrder: z.number().int().default(0),
});

export async function POST(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const body = await req.json();
    const data = categorySchema.parse(body);

    const category = await prisma.category.create({
      data: {
        branchId: user.branchId,
        name: data.name.trim(),
        sortOrder: data.sortOrder,
        isActive: true,
      },
    });
    return created({ category });
  } catch (err) {
    return handleApiError(err);
  }
}
