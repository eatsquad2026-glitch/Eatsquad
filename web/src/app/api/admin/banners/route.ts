import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, notFound, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const bannerSchema = z.object({
  title: z.string().min(2).max(120),
  imageUrl: z.string().url(),
  targetBranchId: z.string().optional().nullable(),
  sortOrder: z.number().int().default(0),
  isActive: z.boolean().default(true),
});

const patchBannerSchema = z.object({
  id: z.string().min(1),
  title: z.string().min(2).max(120).optional(),
  imageUrl: z.string().url().optional(),
  targetBranchId: z.string().optional().nullable(),
  sortOrder: z.number().int().optional(),
  isActive: z.boolean().optional(),
});

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const banners = await prisma.banner.findMany({
      include: {
        targetBranch: { select: { id: true, name: true } },
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
    });
    return ok({ banners });
  } catch (err) {
    return handleApiError(err);
  }
}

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
      include: {
        targetBranch: { select: { id: true, name: true } },
      },
    });
    return created({ banner });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function PATCH(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = patchBannerSchema.parse(body);

    const existing = await prisma.banner.findUnique({ where: { id: data.id } });
    if (!existing) return notFound('Offer banner not found');

    const banner = await prisma.banner.update({
      where: { id: data.id },
      data: {
        ...(data.title !== undefined ? { title: data.title.trim() } : {}),
        ...(data.imageUrl !== undefined ? { imageUrl: data.imageUrl } : {}),
        ...(data.targetBranchId !== undefined
          ? { targetBranchId: data.targetBranchId || null }
          : {}),
        ...(data.sortOrder !== undefined ? { sortOrder: data.sortOrder } : {}),
        ...(data.isActive !== undefined ? { isActive: data.isActive } : {}),
      },
      include: {
        targetBranch: { select: { id: true, name: true } },
      },
    });
    return ok({ banner });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { searchParams } = new URL(req.url);
    const id = searchParams.get('id');
    if (!id) return badRequest('Banner ID required');

    await prisma.banner.delete({ where: { id } });
    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
