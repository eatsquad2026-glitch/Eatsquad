import { NextRequest } from 'next/server';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const createBranchAccountSchema = z.object({
  name: z.string().min(2).max(100),
  email: z.string().email(),
  password: z.string().min(6).max(100),
});

export async function POST(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id: branchId } = await context.params;
    const body = await req.json();
    const data = createBranchAccountSchema.parse(body);

    const branch = await prisma.branch.findUnique({ where: { id: branchId } });
    if (!branch) return notFound('Branch not found');

    const normalizedEmail = data.email.toLowerCase().trim();
    const existing = await prisma.user.findUnique({ where: { email: normalizedEmail } });
    if (existing) {
      return badRequest('An account with this email already exists');
    }

    const passwordHash = await bcrypt.hash(data.password, 10);
    const account = await prisma.user.create({
      data: {
        name: data.name.trim(),
        email: normalizedEmail,
        passwordHash,
        role: UserRole.BRANCH_ADMIN,
        branchId,
        emailVerified: true,
        emailVerifiedAt: new Date(),
        isActive: true,
      },
      select: { id: true, name: true, email: true, role: true, branchId: true, isActive: true },
    });

    return created({ account });
  } catch (err) {
    return handleApiError(err);
  }
}

const updateAccountSchema = z.object({
  userId: z.string().min(1),
  isActive: z.boolean().optional(),
  name: z.string().min(2).max(100).optional(),
  email: z.string().email().optional(),
  newPassword: z.string().min(6).max(100).optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id: branchId } = await context.params;
    const body = await req.json();
    const data = updateAccountSchema.parse(body);

    const account = await prisma.user.findFirst({
      where: { id: data.userId, branchId, role: UserRole.BRANCH_ADMIN },
    });
    if (!account) return notFound('Branch account not found');

    const updateData: Record<string, unknown> = {};
    if (data.isActive !== undefined) updateData.isActive = data.isActive;
    if (data.name) updateData.name = data.name.trim();
    if (data.email) updateData.email = data.email.toLowerCase().trim();
    if (data.newPassword) {
      updateData.passwordHash = await bcrypt.hash(data.newPassword, 10);
    }

    const updated = await prisma.user.update({
      where: { id: account.id },
      data: updateData,
      select: { id: true, name: true, email: true, isActive: true },
    });

    return ok({ account: updated });
  } catch (err) {
    return handleApiError(err);
  }
}

export async function DELETE(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id: branchId } = await context.params;
    const { searchParams } = new URL(req.url);
    const userId = searchParams.get('userId');
    if (!userId) return badRequest('userId is required');

    const account = await prisma.user.findFirst({
      where: { id: userId, branchId, role: UserRole.BRANCH_ADMIN },
    });
    if (!account) return notFound('Branch account not found');

    await prisma.user.delete({ where: { id: account.id } });
    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
