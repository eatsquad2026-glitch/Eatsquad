import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const updateCitySchema = z.object({
  name: z.string().min(2).max(80).optional(),
  deliveryCharge: z.number().int().min(0).max(1000).optional(),
  isActive: z.boolean().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateCitySchema.parse(body);

    const existing = await prisma.city.findUnique({ where: { id } });
    if (!existing) return notFound('City not found');

    const city = await prisma.city.update({
      where: { id },
      data: {
        name: data.name?.trim(),
        deliveryCharge: data.deliveryCharge,
        isActive: data.isActive,
      },
    });
    return ok({ city });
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

    const existing = await prisma.city.findUnique({
      where: { id },
      include: { _count: { select: { branches: true, orders: true, addresses: true } } },
    });
    if (!existing) return notFound('City not found');

    if (existing._count.branches > 0 || existing._count.orders > 0 || existing._count.addresses > 0) {
      return badRequest(
        'Cannot delete a city that has branches, addresses, or orders. Deactivate it or delete its branches first.'
      );
    }

    await prisma.city.delete({ where: { id } });
    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
