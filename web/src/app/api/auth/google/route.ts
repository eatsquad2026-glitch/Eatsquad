import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, unauthorized, handleApiError } from '@/lib/api-response';
import { signAuthToken, SESSION_COOKIE_NAME } from '@/lib/auth';

const googleSchema = z.object({
  idToken: z.string().min(10),
});

interface GoogleTokenInfo {
  sub: string;
  email: string;
  email_verified?: string;
  name?: string;
  aud?: string;
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { idToken } = googleSchema.parse(body);

    const res = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`
    );
    if (!res.ok) {
      return unauthorized('Invalid Google sign-in token');
    }

    const info = (await res.json()) as GoogleTokenInfo;
    if (!info.email || !info.sub) {
      return unauthorized('Google token missing email');
    }

    const expectedClientId = process.env.GOOGLE_CLIENT_ID;
    if (expectedClientId && info.aud !== expectedClientId) {
      return unauthorized('Google token audience mismatch');
    }

    const normalizedEmail = info.email.toLowerCase().trim();
    let user = await prisma.user.findUnique({ where: { email: normalizedEmail } });

    if (user && (!user.isActive || user.deletedAt)) {
      return unauthorized('Your account has been deactivated.');
    }

    if (!user) {
      user = await prisma.user.create({
        data: {
          name: info.name?.trim() || normalizedEmail.split('@')[0],
          email: normalizedEmail,
          googleId: info.sub,
          role: UserRole.CUSTOMER,
          emailVerified: true,
          emailVerifiedAt: new Date(),
        },
      });
    } else if (!user.googleId) {
      user = await prisma.user.update({
        where: { id: user.id },
        data: {
          googleId: info.sub,
          emailVerified: true,
          emailVerifiedAt: user.emailVerifiedAt ?? new Date(),
        },
      });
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
