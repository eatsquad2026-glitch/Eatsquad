import crypto from 'crypto';
import { NextRequest } from 'next/server';
import { z } from 'zod';
import { TokenType } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth, hashPhoneOtp } from '@/lib/auth';
import { cleanTenDigitIndianPhone } from '@/lib/whatsapp';

const verifyOtpSchema = z.object({
  phone: z.string().min(10).max(20),
  code: z
    .string()
    .trim()
    .regex(/^\d{6}$/, 'Please enter the 6-digit verification code.'),
});

const MAX_ATTEMPTS = 5;

export async function POST(req: NextRequest) {
  try {
    const authUser = await requireAuth(req);
    const body = await req.json();
    const { phone, code } = verifyOtpSchema.parse(body);

    const cleanPhone = cleanTenDigitIndianPhone(phone);
    if (!cleanPhone) {
      return badRequest('Please enter a valid 10-digit Indian mobile number.');
    }

    const identifier = `phone:${authUser.id}`;
    const record = await prisma.verificationToken.findFirst({
      where: {
        identifier,
        type: TokenType.PHONE_OTP,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!record) {
      return badRequest(
        'Verification code expired or not found. Please tap Resend OTP.'
      );
    }

    // Parse `${userId}:${storedPhone}:${storedDigest}:${attempts}`
    const parts = record.token.split(':');
    if (parts.length !== 4) {
      await prisma.verificationToken.delete({ where: { id: record.id } });
      return badRequest('Invalid verification session. Please request a new OTP.');
    }

    const [, storedPhone, storedDigest, attemptsStr] = parts;
    const attempts = Number(attemptsStr) || 0;

    if (storedPhone !== cleanPhone) {
      return badRequest(
        'Phone number changed since OTP was sent. Please request a new OTP for this number.'
      );
    }

    const candidateDigest = hashPhoneOtp(authUser.id, cleanPhone, code.trim());
    const storedBuf = Buffer.from(storedDigest, 'hex');
    const candidateBuf = Buffer.from(candidateDigest, 'hex');
    const isMatch =
      storedBuf.length === candidateBuf.length &&
      crypto.timingSafeEqual(storedBuf, candidateBuf);

    if (!isMatch) {
      const nextAttempts = attempts + 1;
      if (nextAttempts >= MAX_ATTEMPTS) {
        await prisma.verificationToken.delete({ where: { id: record.id } });
        return badRequest(
          'Too many incorrect attempts. Please tap Resend OTP to get a new code.'
        );
      }
      await prisma.verificationToken.update({
        where: { id: record.id },
        data: {
          token: `${authUser.id}:${storedPhone}:${storedDigest}:${nextAttempts}`,
        },
      });
      return badRequest(
        `Incorrect verification code. ${MAX_ATTEMPTS - nextAttempts} attempt(s) remaining.`
      );
    }

    // Valid OTP: mark user's mobile number verified and consume token atomically
    const [updatedUser] = await prisma.$transaction([
      prisma.user.update({
        where: { id: authUser.id },
        data: {
          phone: cleanPhone,
          phoneVerified: true,
          phoneVerifiedAt: new Date(),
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
      }),
      prisma.verificationToken.deleteMany({
        where: { identifier, type: TokenType.PHONE_OTP },
      }),
    ]);

    return ok({
      verified: true,
      user: updatedUser,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
