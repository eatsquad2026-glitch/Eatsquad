import { NextRequest } from 'next/server';
import { z } from 'zod';
import { Prisma, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const branches = await prisma.branch.findMany({
      include: {
        city: { select: { id: true, name: true } },
        admins: {
          where: { role: UserRole.BRANCH_ADMIN },
          select: { id: true, name: true, email: true, isActive: true },
        },
        _count: { select: { orders: true, menuItems: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return ok({ branches });
  } catch (err) {
    return handleApiError(err);
  }
}

const timingSlotSchema = z.object({
  open: z.string().min(1).max(20),
  close: z.string().min(1).max(20),
});

const WEEKDAY_ENUM = z.enum(['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']);

const branchSchema = z.object({
  cityId: z.string().min(1).optional(),
  cityName: z.string().min(2).max(80).optional(),
  name: z.string().min(2).max(120),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  address: z.string().min(5).max(300),
  phone: z.string().min(8).max(20),
  whatsappNumber: z.string().max(20).optional().nullable(),
  mapsUrl: z.string().url().optional().nullable().or(z.literal('')),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  deliveryRadiusKm: z.number().min(0.5).max(20000).default(5),
  perKmCharge: z.number().int().min(0).max(500).default(15),
  openingHours: z.array(timingSlotSchema).optional().nullable(),
  closedDays: z.array(WEEKDAY_ENUM).optional().nullable(),
  isServiceActive: z.boolean().default(true),
  isOpen: z.boolean().default(true),
  isDelayed: z.boolean().default(false),
  isStarRated: z.boolean().default(false),
  isPureVeg: z.boolean().default(false),
  isSeafood: z.boolean().default(false),
  isSweets: z.boolean().default(false),
});

async function resolveCityId(cityId?: string, cityName?: string, perKmCharge = 15) {
  if (cityId) return cityId;
  const trimmed = cityName?.trim();
  if (!trimmed) return null;

  const existing = await prisma.city.findFirst({
    where: { name: { equals: trimmed, mode: 'insensitive' } },
  });
  if (existing) return existing.id;

  const createdCity = await prisma.city.create({
    data: { name: trimmed, deliveryCharge: perKmCharge, isActive: true },
  });
  return createdCity.id;
}

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = branchSchema.parse(body);

    const resolvedCityId = await resolveCityId(
      data.cityId,
      data.cityName,
      data.perKmCharge
    );
    if (!resolvedCityId) {
      return badRequest('City name is required.');
    }

    const branch = await prisma.branch.create({
      data: {
        cityId: resolvedCityId,
        name: data.name.trim(),
        description: data.description?.trim() ?? null,
        imageUrl: data.imageUrl || null,
        address: data.address.trim(),
        phone: data.phone.trim(),
        whatsappNumber: data.whatsappNumber?.trim() ?? null,
        mapsUrl: data.mapsUrl || null,
        latitude: data.latitude ?? null,
        longitude: data.longitude ?? null,
        deliveryRadiusKm: data.deliveryRadiusKm,
        perKmCharge: data.perKmCharge,
        openingHours:
          data.openingHours && data.openingHours.length > 0
            ? (data.openingHours as Prisma.InputJsonValue)
            : Prisma.JsonNull,
        closedDays:
          data.closedDays && data.closedDays.length > 0
            ? (data.closedDays as Prisma.InputJsonValue)
            : Prisma.JsonNull,
        isServiceActive: data.isServiceActive,
        isOpen: data.isOpen,
        isDelayed: data.isDelayed,
        isStarRated: data.isStarRated,
        isPureVeg: data.isPureVeg,
        isSeafood: data.isSeafood,
        isSweets: data.isSweets,
      },
      include: { city: { select: { id: true, name: true } } },
    });

    return created({ branch });
  } catch (err) {
    return handleApiError(err);
  }
}
