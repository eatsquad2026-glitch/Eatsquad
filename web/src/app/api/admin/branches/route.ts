import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const branches = await prisma.branch.findMany({
      include: {
        city: { select: { id: true, name: true } },
        admins: {
          where: { role: UserRole.BRANCH_ADMIN },
          select: { id: true, name: true, email: true, isActive: true },
        },
        _count: { select: { orders: true, menuItems: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return ok({ branches });
  } catch (err) {
    return handleApiError(err);
  }
}

const branchSchema = z.object({
  cityId: z.string().min(1),
  name: z.string().min(2).max(120),
  description: z.string().max(400).optional().nullable(),
  imageUrl: z.string().url().optional().nullable().or(z.literal('')),
  address: z.string().min(5).max(300),
  phone: z.string().min(8).max(20),
  whatsappNumber: z.string().max(20).optional().nullable(),
  isServiceActive: z.boolean().default(true),
  isOpen: z.boolean().default(true),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const data = branchSchema.parse(body);

    const branch = await prisma.branch.create({
      data: {
        cityId: data.cityId,
        name: data.name.trim(),
        description: data.description?.trim() ?? null,
        imageUrl: data.imageUrl || null,
        address: data.address.trim(),
        phone: data.phone.trim(),
        whatsappNumber: data.whatsappNumber?.trim() ?? null,
        isServiceActive: data.isServiceActive,
        isOpen: data.isOpen,
      },
      include: { city: { select: { id: true, name: true } } },
    });

    return created({ branch });
  } catch (err) {
    return handleApiError(err);
  }
}
