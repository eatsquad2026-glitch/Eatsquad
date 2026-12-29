import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, forbidden, handleApiError } from '@/lib/api-response';
import { requireAuth, SESSION_COOKIE_NAME } from '@/lib/auth';
import { cleanTenDigitIndianPhone } from '@/lib/whatsapp';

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

    const incomingPhone =
      data.phone === undefined
        ? undefined
        : data.phone === null || data.phone.trim() === ''
          ? null
          : cleanTenDigitIndianPhone(data.phone) ?? data.phone.trim();

    const phoneChanged =
      incomingPhone !== undefined &&
      (incomingPhone ?? '') !== (authUser.phone ?? '');

    const updated = await prisma.user.update({
      where: { id: authUser.id },
      data: {
        name: data.name?.trim(),
        phone: incomingPhone,
        ...(phoneChanged
          ? { phoneVerified: false, phoneVerifiedAt: null }
          : {}),
      },
      select: {
        id: true,
        name: true,
        email: true,
        phone: true,
        phoneVerified: true,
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
