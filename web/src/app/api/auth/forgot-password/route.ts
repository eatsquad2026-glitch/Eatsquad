import { NextRequest } from 'next/server';
import crypto from 'crypto';
import { z } from 'zod';
import { TokenType } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { sendTransactionalEmail } from '@/lib/email';

const forgotSchema = z.object({
  email: z.string().email(),
});

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { email } = forgotSchema.parse(body);
    const normalizedEmail = email.toLowerCase().trim();

    const user = await prisma.user.findUnique({ where: { email: normalizedEmail } });

    if (user && user.isActive && !user.deletedAt) {
      const otp = crypto.randomInt(100000, 999999).toString();
      await prisma.verificationToken.deleteMany({
        where: { identifier: normalizedEmail, type: TokenType.PASSWORD_RESET },
      });
      await prisma.verificationToken.create({
        data: {
          identifier: normalizedEmail,
          token: otp,
          type: TokenType.PASSWORD_RESET,
          expiresAt: new Date(Date.now() + 1000 * 60 * 30),
        },
      });
      await sendTransactionalEmail({
        to: normalizedEmail,
        subject: 'Reset your Eatsquad password',
        html: `<p>Hi ${user.name},</p><p>Your Eatsquad password reset code is: <strong>${otp}</strong></p><p>This code expires in 30 minutes.</p>`,
      });
    }

    return ok({
      message: 'If an account exists with that email, a password reset code has been sent.',
    });
  } catch (err) {
    return handleApiError(err);
  }
}
