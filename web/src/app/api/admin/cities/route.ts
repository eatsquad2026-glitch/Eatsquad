import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const cities = await prisma.city.findMany({
      include: { _count: { select: { branches: true } } },
      orderBy: { name: 'asc' },
    });
    return ok({ cities });
  } catch (err) {
    return handleApiError(err);
  }
}

const citySchema = z.object({
  name: z.string().min(2).max(80),
  deliveryCharge: z.number().int().min(0).max(1000).default(40),
  isActive: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = citySchema.parse(body);

    const existing = await prisma.city.findFirst({
      where: { name: { equals: data.name.trim(), mode: 'insensitive' } },
    });
    if (existing) {
      return badRequest('City already exists');
    }

    const city = await prisma.city.create({
      data: {
        name: data.name.trim(),
        deliveryCharge: data.deliveryCharge,
        isActive: data.isActive,
      },
    });
    return created({ city });
  } catch (err) {
    return handleApiError(err);
  }
}
