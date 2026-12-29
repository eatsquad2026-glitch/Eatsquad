import crypto from 'crypto';
import { NextRequest } from 'next/server';
import { z } from 'zod';
import { TokenType } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, HttpError, handleApiError } from '@/lib/api-response';
import { requireAuth, hashPhoneOtp } from '@/lib/auth';
import {
  cleanTenDigitIndianPhone,
  isWhatsAppConfigured,
  sendWhatsAppOtpDetailed,
} from '@/lib/whatsapp';

const sendOtpSchema = z.object({
  phone: z.string().min(10).max(20),
});

const RESEND_COOLDOWN_MS = 55 * 1000;
const OTP_TTL_MS = 10 * 60 * 1000;

export async function POST(req: NextRequest) {
  try {
    const user = await requireAuth(req);
    const body = await req.json();
    const { phone } = sendOtpSchema.parse(body);

    const cleanPhone = cleanTenDigitIndianPhone(phone);
    if (!cleanPhone) {
      return badRequest(
        'Please enter a valid 10-digit Indian mobile number.'
      );
    }

    const identifier = `phone:${user.id}`;

    // Opportunistically purge expired OTP tokens
    await prisma.verificationToken.deleteMany({
      where: {
        type: TokenType.PHONE_OTP,
        expiresAt: { lt: new Date() },
      },
    });

    // Enforce 55-second resend cooldown per user
    const latest = await prisma.verificationToken.findFirst({
      where: {
        identifier,
        type: TokenType.PHONE_OTP,
      },
      orderBy: { createdAt: 'desc' },
    });

    if (latest) {
      const elapsed = Date.now() - latest.createdAt.getTime();
      if (elapsed < RESEND_COOLDOWN_MS) {
        const waitSec = Math.ceil((RESEND_COOLDOWN_MS - elapsed) / 1000);
        throw new HttpError(
          429,
          `Please wait ${waitSec}s before requesting another OTP.`
        );
      }
    }

    const otpCode = String(crypto.randomInt(100000, 1000000));
    const digest = hashPhoneOtp(user.id, cleanPhone, otpCode);

    // Format: `${userId}:${cleanPhone}:${digest}:0` (0 = failed attempts counter, globally unique)
    const packedToken = `${user.id}:${cleanPhone}:${digest}:0`;

    // Replace any previous phone OTP tokens for this user
    await prisma.verificationToken.deleteMany({
      where: {
        identifier,
        type: TokenType.PHONE_OTP,
      },
    });

    const createdRecord = await prisma.verificationToken.create({
      data: {
        identifier,
        token: packedToken,
        type: TokenType.PHONE_OTP,
        expiresAt: new Date(Date.now() + OTP_TTL_MS),
      },
    });

    if (!isWhatsAppConfigured()) {
      if (process.env.NODE_ENV !== 'production') {
        console.info(
          `[DEV WhatsApp OTP] +91${cleanPhone} -> ${otpCode} (WHATSAPP_TOKEN not set)`
        );
        return ok({
          sent: true,
          phone: cleanPhone,
          cooldownSeconds: 60,
          message: 'Verification code generated (dev console log).',
        });
      }
      await prisma.verificationToken.delete({ where: { id: createdRecord.id } });
      throw new HttpError(
        503,
        'WhatsApp verification service is not configured yet. Please contact support.'
      );
    }

    const sendRes = await sendWhatsAppOtpDetailed(cleanPhone, otpCode);
    if (!sendRes.ok) {
      await prisma.verificationToken.delete({ where: { id: createdRecord.id } });
      if (sendRes.metaCode === 131026 || sendRes.metaCode === 131030) {
        return badRequest(
          'This mobile number is not active on WhatsApp. Please enter a WhatsApp-registered mobile number.'
        );
      }
      if (sendRes.metaCode === 130429 || sendRes.metaCode === 80007) {
        throw new HttpError(
          429,
          'Too many OTP requests right now. Please wait a minute and try again.'
        );
      }
      throw new HttpError(
        502,
        'Could not deliver OTP on WhatsApp right now. Please check your number and try again.'
      );
    }

    return ok({
      sent: true,
      phone: cleanPhone,
      cooldownSeconds: 60,
      message: `OTP sent to WhatsApp +91 ${cleanPhone}`,
    });
  } catch (err) {
    return handleApiError(err);
  }
}
