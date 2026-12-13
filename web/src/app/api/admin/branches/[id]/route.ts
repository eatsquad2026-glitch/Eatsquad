import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, badRequest, notFound, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

const updateBranchSchema = z.object({
  cityId: z.string().min(1).optional(),
  name: z.string().min(2).max(120).optional(),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  address: z.string().min(5).max(300).optional(),
  phone: z.string().min(8).max(20).optional(),
  whatsappNumber: z.string().max(20).optional().nullable(),
  isServiceActive: z.boolean().optional(),
  isOpen: z.boolean().optional(),
});

export async function PATCH(
  req: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const { id } = await context.params;
    const body = await req.json();
    const data = updateBranchSchema.parse(body);

    const existing = await prisma.branch.findUnique({ where: { id } });
    if (!existing) return notFound('Branch not found');

    const branch = await prisma.branch.update({
      where: { id },
      data: {
        cityId: data.cityId,
        name: data.name?.trim(),
        description: data.description === undefined ? undefined : data.description?.trim() ?? null,
        imageUrl: data.imageUrl === undefined ? undefined : data.imageUrl || null,
        address: data.address?.trim(),
        phone: data.phone?.trim(),
        whatsappNumber:
          data.whatsappNumber === undefined ? undefined : data.whatsappNumber?.trim() ?? null,
        isServiceActive: data.isServiceActive,
        isOpen: data.isOpen,
      },
      include: { city: { select: { id: true, name: true } } },
    });

    return ok({ branch });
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
    const { id } = await context.params;

    const existing = await prisma.branch.findUnique({
      where: { id },
      include: { _count: { select: { orders: true } } },
    });
    if (!existing) return notFound('Branch not found');

    if (existing._count.orders > 0) {
      return badRequest(
        'Cannot permanently delete a branch that already has historical orders. Use "Deactivate Branch" instead.'
      );
    }

    await prisma.$transaction(async (tx) => {
      await tx.user.deleteMany({ where: { branchId: id, role: UserRole.BRANCH_ADMIN } });
      await tx.menuItem.deleteMany({ where: { branchId: id } });
      await tx.category.deleteMany({ where: { branchId: id } });
      await tx.branch.delete({ where: { id } });
    });

    return ok({ deleted: true });
  } catch (err) {
    return handleApiError(err);
  }
}
