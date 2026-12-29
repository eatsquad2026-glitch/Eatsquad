import { NextRequest } from 'next/server';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, unauthorized, handleApiError } from '@/lib/api-response';
import { SESSION_COOKIE_NAME, signAuthToken } from '@/lib/auth';

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(6),
});

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { email, password } = loginSchema.parse(body);

    const user = await prisma.user.findUnique({
      where: { email: email.toLowerCase().trim() },
      include: { branch: { select: { id: true, name: true, isServiceActive: true, isOpen: true } } },
    });

    if (!user || !user.passwordHash || user.deletedAt) {
      return unauthorized('Invalid email or password');
    }

    if (!user.isActive) {
      return unauthorized('Your account has been deactivated. Please contact support.');
    }

    const valid = await bcrypt.compare(password, user.passwordHash);
    if (!valid) {
      return unauthorized('Invalid email or password');
    }

    if (user.role === 'CUSTOMER' && !user.emailVerified) {
      return badRequest('Please verify your email address before signing in.');
    }

    const token = await signAuthToken({
      sub: user.id,
      role: user.role,
      branchId: user.branchId ?? null,
    });

    const response = ok({
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        phoneVerified: user.phoneVerified,
        role: user.role,
        branchId: user.branchId,
        branch: user.branch,
      },
    });

    response.cookies.set(SESSION_COOKIE_NAME, token, {
      httpOnly: true,
      sameSite: 'lax',
      secure: process.env.NODE_ENV === 'production',
      path: '/',
      maxAge: 60 * 60 * 24 * 30,
    });

    return response;
  } catch (err) {
    return handleApiError(err);
  }
}
