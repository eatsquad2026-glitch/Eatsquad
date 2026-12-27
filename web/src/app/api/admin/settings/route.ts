import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const [settings, banners] = await Promise.all([
      prisma.platformSetting.upsert({
        where: { id: 'default' },
        update: {},
        create: { id: 'default' },
      }),
      prisma.banner.findMany({
        include: { targetBranch: { select: { id: true, name: true } } },
        orderBy: { sortOrder: 'asc' },
      }),
    ]);
    return ok({ settings, banners });
  } catch (err) {
    return handleApiError(err);
  }
}

const settingsSchema = z.object({
  minimumOrderAmount: z.number().int().min(0).max(10000).optional(),
  defaultDeliveryCharge: z.number().int().min(0).max(1000).optional(),
  supportPhone: z.string().max(30).optional(),
  supportWhatsapp: z.string().max(30).optional(),
  supportEmail: z.string().email().or(z.literal('')).optional(),
  aboutText: z.string().max(4000).optional(),
  isAppDown: z.boolean().optional(),
  appDownMessage: z.string().max(500).optional(),
});

export async function PATCH(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = settingsSchema.parse(body);

    const settings = await prisma.platformSetting.upsert({
      where: { id: 'default' },
      update: data,
      create: { id: 'default', ...data },
    });
    return ok({ settings });
  } catch (err) {
    return handleApiError(err);
  }
}
