import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const bannerSchema = z.object({
  title: z.string().min(2).max(120),
  imageUrl: z.string().url(),
  targetBranchId: z.string().optional().nullable(),
  sortOrder: z.number().int().default(0),
  isActive: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = bannerSchema.parse(body);

    const banner = await prisma.banner.create({
      data: {
        title: data.title.trim(),
        imageUrl: data.imageUrl,
        targetBranchId: data.targetBranchId || null,
        sortOrder: data.sortOrder,
        isActive: data.isActive,
      },
    });
    return created({ banner });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { searchParams } = new URL(req.url);
    const id = searchParams.get('id');
    if (!id) return notFound('Banner ID required');

    await prisma.banner.delete({ where: { id } });
    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
