import { NextRequest } from 'next/server';
import { z } from 'zod';
import { TokenType } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import { signAuthToken, SESSION_COOKIE_NAME } from '@/lib/auth';

const verifySchema = z.object({
  email: z.string().email(),
  code: z.string().min(4).max(20),
});

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { email, code } = verifySchema.parse(body);
    const normalizedEmail = email.toLowerCase().trim();

    const record = await prisma.verificationToken.findFirst({
      where: {
        identifier: normalizedEmail,
        token: code.trim(),
        type: TokenType.EMAIL_VERIFY,
        expiresAt: { gt: new Date() },
      },
    });

    if (!record) {
      return badRequest('Invalid or expired verification code');
    }

    const user = await prisma.user.update({
      where: { email: normalizedEmail },
      data: { emailVerified: true, emailVerifiedAt: new Date() },
    });

    await prisma.verificationToken.delete({ where: { id: record.id } });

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
