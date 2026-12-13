import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;

    const customer = await prisma.user.findFirst({
      where: { id, role: UserRole.CUSTOMER },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        isActive: true,
        createdAt: true,
        orders: {
          orderBy: { placedAt: 'desc' },
          include: { branch: { select: { name: true } } },
        },
      },
    });
    if (!customer) return notFound('Customer not found');

    return ok({ customer });
  } catch (err) {
    return handleApiError(err);
  }
}

const toggleCustomerSchema = z.object({
  isActive: z.boolean(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const { isActive } = toggleCustomerSchema.parse(body);

    const existing = await prisma.user.findFirst({
      where: { id, role: UserRole.CUSTOMER },
    });
    if (!existing) return notFound('Customer not found');

    const customer = await prisma.user.update({
      where: { id },
      data: { isActive },
      select: { id: true, name: true, email: true, isActive: true },
    });

    return ok({ customer });
  } catch (err) {
    return handleApiError(err);
  }
}
