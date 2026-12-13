import { NextRequest } from 'next/server';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { TokenType } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, handleApiError } from '@/lib/api-response';

const resetSchema = z.object({
  email: z.string().email(),
  code: z.string().min(4).max(20),
  newPassword: z.string().min(6).max(100),
});

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { email, code, newPassword } = resetSchema.parse(body);
    const normalizedEmail = email.toLowerCase().trim();

    const record = await prisma.verificationToken.findFirst({
      where: {
        identifier: normalizedEmail,
        token: code.trim(),
        type: TokenType.PASSWORD_RESET,
        expiresAt: { gt: new Date() },
      },
    });

    if (!record) {
      return badRequest('Invalid or expired reset code');
    }

    const passwordHash = await bcrypt.hash(newPassword, 10);

    await prisma.user.update({
      where: { email: normalizedEmail },
      data: { passwordHash, emailVerified: true },
    });

    await prisma.verificationToken.delete({ where: { id: record.id } });

    return ok({ message: 'Password updated successfully.' });
  } catch (err) {
    return handleApiError(err);
  }
}
