import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, forbidden, handleApiError } from '@/lib/api-response';
import { requireAuth, SESSION_COOKIE_NAME } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    const user = await requireAuth(req);
    return ok({ user });
  } catch (err) {
    return handleApiError(err);
  }
}

const updateProfileSchema = z.object({
  name: z.string().min(2).max(100).optional(),
  phone: z.string().min(8).max(20).optional().nullable(),
});

export async function PATCH(req: NextRequest) {
  try {
    const authUser = await requireAuth(req);
    const body = await req.json();
    const data = updateProfileSchema.parse(body);

    const updated = await prisma.user.update({
      where: { id: authUser.id },
      data: {
        name: data.name?.trim(),
        phone: data.phone === undefined ? undefined : data.phone?.trim() ?? null,
      },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        role: true,
        branchId: true,
      },
    });

    return ok({ user: updated });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(req: NextRequest) {
  try {
    const authUser = await requireAuth(req);
    if (authUser.role !== 'CUSTOMER') {
      return forbidden('Only customer accounts can be self-deleted');
    }

    await prisma.user.update({
      where: { id: authUser.id },
      data: {
        isActive: false,
        deletedAt: new Date(),
      },
    });

    const response = ok({ deleted: true });
    response.cookies.set(SESSION_COOKIE_NAME, '', {
      httpOnly: true,
      sameSite: 'lax',
      path: '/',
      maxAge: 0,
    });
    return response;
  } catch (err) {
    return handleApiError(err);
  }
}
