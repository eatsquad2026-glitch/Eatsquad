import { NextRequest } from 'next/server';
import { z } from 'zod';
import { prisma } from '@/lib/prisma';
import { ok, created, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function GET(req: NextRequest) {
  try {
    const user = await requireAuth(req);
    const addresses = await prisma.customerAddress.findMany({
      where: { userId: user.id },
      include: { city: { select: { id: true, name: true, deliveryCharge: true } } },
      orderBy: [{ isDefault: 'desc' }, { createdAt: 'desc' }],
    });
    return ok({ addresses });
  } catch (err) {
    return handleApiError(err);
  }
}

const addressSchema = z.object({
  cityId: z.string().min(1),
  label: z.string().min(1).max(40).default('Home'),
  addressLine: z.string().min(5).max(300),
  landmark: z.string().max(150).optional().nullable(),
  contactPhone: z.string().min(8).max(20),
  latitude: z.number().finite().min(-90).max(90).optional().nullable(),
  longitude: z.number().finite().min(-180).max(180).optional().nullable(),
  isDefault: z.boolean().optional(),
});

export async function POST(req: NextRequest) {
  try {
    const user = await requireAuth(req);
    const body = await req.json();
    const data = addressSchema.parse(body);

    const address = await prisma.$transaction(
      async (tx) => {
        if (data.isDefault) {
          await tx.customerAddress.updateMany({
            where: { userId: user.id },
            data: { isDefault: false },
          });
        }
        return tx.customerAddress.create({
          data: {
            userId: user.id,
            cityId: data.cityId,
            label: data.label.trim(),
            addressLine: data.addressLine.trim(),
            landmark: data.landmark?.trim() ?? null,
            contactPhone: data.contactPhone.trim(),
            latitude: data.latitude ?? null,
            longitude: data.longitude ?? null,
            isDefault: data.isDefault ?? false,
          },
          include: { city: { select: { id: true, name: true, deliveryCharge: true } } },
        });
      },
      { maxWait: 10000, timeout: 15000 }
    );

    return created({ address });
  } catch (err) {
    return handleApiError(err);
  }
}
