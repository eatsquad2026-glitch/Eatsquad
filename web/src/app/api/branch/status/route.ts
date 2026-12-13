import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { requireBranchAdmin } from '@/lib/auth';

const statusSchema = z.object({
  isOpen: z.boolean(),
});

export async function PATCH(req: NextRequest) {
  try {
    const user = await requireBranchAdmin(req);
    const body = await req.json();
    const { isOpen } = statusSchema.parse(body);

    const branch = await prisma.branch.update({
      where: { id: user.branchId },
      data: { isOpen },
      select: { id: true, name: true, isOpen: true, isServiceActive: true },
    });

    return ok({ branch });
  } catch (err) {
    return handleApiError(err);
  }
}
