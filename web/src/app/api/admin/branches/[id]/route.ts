import { NextRequest } from 'next/server';
import { z } from 'zod';
import { Prisma, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const timingSlotSchema = z.object({
  open: z.string().min(1).max(20),
  close: z.string().min(1).max(20),
});

const WEEKDAY_ENUM = z.enum(['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']);

const updateBranchSchema = z.object({
  cityId: z.string().min(1).optional(),
  cityName: z.string().min(2).max(80).optional(),
  name: z.string().min(2).max(120).optional(),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  address: z.string().min(5).max(300).optional(),
  phone: z.string().min(8).max(20).optional(),
  whatsappNumber: z.string().max(20).optional().nullable(),
  mapsUrl: z.string().url().optional().nullable().or(z.literal('')),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  deliveryRadiusKm: z.number().min(0.5).max(20000).optional(),
  perKmCharge: z.number().int().min(0).max(500).optional(),
  openingHours: z.array(timingSlotSchema).optional().nullable(),
  closedDays: z.array(WEEKDAY_ENUM).optional().nullable(),
  isServiceActive: z.boolean().optional(),
  isOpen: z.boolean().optional(),
  overrideMode: z.enum(['AUTO', 'FORCE_OPEN', 'FORCE_CLOSED']).optional(),
  isDelayed: z.boolean().optional(),
  isStarRated: z.boolean().optional(),
  isPureVeg: z.boolean().optional(),
  isSeafood: z.boolean().optional(),
  isSweets: z.boolean().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateBranchSchema.parse(body);

    const existing = await prisma.branch.findUnique({ where: { id } });
    if (!existing) return notFound('Branch not found');

    let resolvedCityId = data.cityId;
    if (!resolvedCityId && data.cityName?.trim()) {
      const city = await prisma.city.findFirst({
        where: { name: { equals: data.cityName.trim(), mode: 'insensitive' } },
      });
      if (city) {
        resolvedCityId = city.id;
      } else {
        const createdCity = await prisma.city.create({
          data: {
            name: data.cityName.trim(),
            deliveryCharge: data.perKmCharge ?? existing.perKmCharge,
            isActive: true,
          },
        });
        resolvedCityId = createdCity.id;
      }
    }

    const branch = await prisma.branch.update({
      where: { id },
      data: {
        cityId: resolvedCityId,
        name: data.name?.trim(),
        description:
          data.description === undefined ? undefined : data.description?.trim() ?? null,
        imageUrl: data.imageUrl === undefined ? undefined : data.imageUrl || null,
        address: data.address?.trim(),
        phone: data.phone?.trim(),
        whatsappNumber:
          data.whatsappNumber === undefined
            ? undefined
            : data.whatsappNumber?.trim() ?? null,
        mapsUrl: data.mapsUrl === undefined ? undefined : data.mapsUrl || null,
        latitude: data.latitude,
        longitude: data.longitude,
        deliveryRadiusKm: data.deliveryRadiusKm,
        perKmCharge: data.perKmCharge,
        openingHours:
          data.openingHours === undefined
            ? undefined
            : data.openingHours && data.openingHours.length > 0
              ? (data.openingHours as Prisma.InputJsonValue)
              : Prisma.JsonNull,
        closedDays:
          data.closedDays === undefined
            ? undefined
            : data.closedDays && data.closedDays.length > 0
              ? (data.closedDays as Prisma.InputJsonValue)
              : Prisma.JsonNull,
        isServiceActive: data.isServiceActive,
        isOpen:
          data.overrideMode === 'FORCE_CLOSED'
            ? false
            : data.overrideMode === 'FORCE_OPEN' || data.overrideMode === 'AUTO'
              ? true
              : data.isOpen,
        overrideMode: data.overrideMode,
        isDelayed: data.isDelayed,
        isStarRated: data.isStarRated,
        isPureVeg: data.isPureVeg,
        isSeafood: data.isSeafood,
        isSweets: data.isSweets,
      },
      include: { city: { select: { id: true, name: true } } },
    });

    return ok({ branch });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;

    const existing = await prisma.branch.findUnique({
      where: { id },
      include: { _count: { select: { orders: true } } },
    });
    if (!existing) return notFound('Branch not found');

    if (existing._count.orders > 0) {
      return badRequest(
        'Cannot permanently delete a branch that already has historical orders. Use "Deactivate Branch" instead.'
      );
    }

    await prisma.$transaction(async (tx) => {
      await tx.user.deleteMany({ where: { branchId: id, role: UserRole.BRANCH_ADMIN } });
      await tx.menuItem.deleteMany({ where: { branchId: id } });
      await tx.category.deleteMany({ where: { branchId: id } });
      await tx.branch.delete({ where: { id } });
    });

    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
