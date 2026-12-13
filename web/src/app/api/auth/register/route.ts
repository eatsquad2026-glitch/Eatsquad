import { NextRequest } from 'next/server';
import bcrypt from 'bcryptjs';
import crypto from 'crypto';
import { z } from 'zod';
import { TokenType, UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { created, badRequest, handleApiError } from '@/lib/api-response';
import { sendTransactionalEmail } from '@/lib/email';

const registerSchema = z.object({
  name: z.string().min(2).max(100),
  email: z.string().email(),
  phone: z.string().min(8).max(20).optional(),
  password: z.string().min(6).max(100),
});

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const data = registerSchema.parse(body);
    const normalizedEmail = data.email.toLowerCase().trim();

    const existing = await prisma.user.findUnique({ where: { email: normalizedEmail } });
    if (existing && !existing.deletedAt) {
      return badRequest('An account with this email already exists');
    }

    const passwordHash = await bcrypt.hash(data.password, 10);
    const otp = crypto.randomInt(100000, 999999).toString();

    const user = existing
      ? await prisma.user.update({
          where: { id: existing.id },
          data: {
            name: data.name.trim(),
            phone: data.phone?.trim(),
            passwordHash,
            role: UserRole.CUSTOMER,
            isActive: true,
            emailVerified: false,
            deletedAt: null,
          },
        })
      : await prisma.user.create({
          data: {
            name: data.name.trim(),
            email: normalizedEmail,
            phone: data.phone?.trim(),
            passwordHash,
            role: UserRole.CUSTOMER,
            emailVerified: false,
          },
        });

    await prisma.verificationToken.deleteMany({
      where: { identifier: normalizedEmail, type: TokenType.EMAIL_VERIFY },
    });

    await prisma.verificationToken.create({
      data: {
        identifier: normalizedEmail,
        token: otp,
        type: TokenType.EMAIL_VERIFY,
        expiresAt: new Date(Date.now() + 1000 * 60 * 30), // 30 minutes
      },
    });

    await sendTransactionalEmail({
      to: normalizedEmail,
      subject: 'Verify your Eatsquad account',
      html: `<p>Hi ${user.name},</p><p>Your Eatsquad verification code is: <strong>${otp}</strong></p><p>This code expires in 30 minutes.</p>`,
    });

    return created({
      message: 'Account created. Please check your email for the verification code.',
      email: normalizedEmail,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
