import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

const statusSchema = z.object({
  isOpen: z.boolean().optional(),
  overrideMode: z.enum(['AUTO', 'FORCE_OPEN', 'FORCE_CLOSED']).optional(),
});

export async function PATCH(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const body = await req.json();
    const { isOpen, overrideMode } = statusSchema.parse(body);

    const nextMode =
      overrideMode ??
      (isOpen === false ? 'FORCE_CLOSED' : isOpen === true ? 'FORCE_OPEN' : undefined);
    const nextIsOpen =
      nextMode === 'FORCE_CLOSED'
        ? false
        : nextMode === 'FORCE_OPEN' || nextMode === 'AUTO'
          ? true
          : isOpen;

    const branch = await prisma.branch.update({
      where: { id: user.branchId },
      data: {
        ...(nextMode !== undefined ? { overrideMode: nextMode } : {}),
        ...(nextIsOpen !== undefined ? { isOpen: nextIsOpen } : {}),
      },
      select: {
        id: true,
        name: true,
        isOpen: true,
        overrideMode: true,
        isServiceActive: true,
      },
    });

    return ok({ branch });
  } catch (err) {
    return handleApiError(err);
  }
}
