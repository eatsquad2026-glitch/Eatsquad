import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';
import { formatOrderCode } from '@/lib/order-helpers';

export async function GET(req: NextRequest) {
  try {
    const user = await requireAuth(req);
    const orders = await prisma.order.findMany({
      where: { customerId: user.id },
      include: {
        branch: { select: { id: true, name: true, phone: true, imageUrl: true } },
        city: { select: { id: true, name: true } },
        items: {
          include: {
            menuItem: { select: { imageUrl: true } },
          },
        },
      },
      orderBy: { placedAt: 'desc' },
    });
    return ok({ orders });
  } catch (err) {
    return handleApiError(err);
  }
}

const createOrderSchema = z.object({
  branchId: z.string().min(1),
  cityId: z.string().min(1),
  deliveryAddress: z.string().min(5).max(400),
  contactPhone: z.string().min(8).max(20),
  deliveryInstructions: z.string().max(300).optional().nullable(),
  items: z
    .array(
      z.object({
        menuItemId: z.string().min(1),
        quantity: z.number().int().min(1).max(50),
      })
    )
    .min(1),
});

export async function POST(req: NextRequest) {
  try {
    const user = await requireAuth(req, [UserRole.CUSTOMER]);
    const body = await req.json();
    const data = createOrderSchema.parse(body);

    const [branch, city, settings] = await Promise.all([
      prisma.branch.findUnique({ where: { id: data.branchId } }),
      prisma.city.findUnique({ where: { id: data.cityId } }),
      prisma.platformSetting.findUnique({ where: { id: 'default' } }),
    ]);

    if (!branch || !branch.isServiceActive) {
      return badRequest('Selected restaurant branch is not available');
    }
    if (!branch.isOpen) {
      return badRequest('Selected restaurant branch is currently closed');
    }
    if (!city || !city.isActive) {
      return badRequest('Selected delivery city is not active');
    }
    if (branch.cityId !== city.id) {
      return badRequest('Restaurant branch does not serve the selected city');
    }

    const menuItemIds = [...new Set(data.items.map((i) => i.menuItemId))];
    const dbItems = await prisma.menuItem.findMany({
      where: {
        id: { in: menuItemIds },
        branchId: branch.id,
        isActive: true,
      },
    });

    if (dbItems.length !== menuItemIds.length) {
      return badRequest('All items must belong to the same active restaurant branch');
    }

    const itemMap = new Map(dbItems.map((i) => [i.id, i]));
    let subtotal = 0;

    const orderItemsData = data.items.map((requested) => {
      const dbItem = itemMap.get(requested.menuItemId);
      if (!dbItem) {
        throw new Error('Menu item mismatch');
      }
      if (!dbItem.isAvailable) {
        throw new Error(`"${dbItem.name}" is currently unavailable`);
      }
      const lineTotal = dbItem.price * requested.quantity;
      subtotal += lineTotal;
      return {
        menuItemId: dbItem.id,
        itemName: dbItem.name,
        unitPrice: dbItem.price,
        quantity: requested.quantity,
        lineTotal,
        isVeg: dbItem.isVeg,
      };
    });

    const minOrder = settings?.minimumOrderAmount ?? 0;
    if (subtotal < minOrder) {
      return badRequest(`Minimum order amount is ₹${minOrder}`);
    }

    const deliveryCharge = city.deliveryCharge ?? settings?.defaultDeliveryCharge ?? 0;
    const totalAmount = subtotal + deliveryCharge;

    const order = await prisma.$transaction(async (tx) => {
      const createdOrder = await tx.order.create({
        data: {
          orderCode: `TEMP-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
          customerId: user.id,
          branchId: branch.id,
          cityId: city.id,
          deliveryAddress: data.deliveryAddress.trim(),
          contactPhone: data.contactPhone.trim(),
          deliveryInstructions: data.deliveryInstructions?.trim() ?? null,
          subtotal,
          deliveryCharge,
          totalAmount,
          paymentMethod: 'COD',
          items: {
            create: orderItemsData,
          },
        },
      });

      const finalCode = formatOrderCode(createdOrder.orderNumber);
      return tx.order.update({
        where: { id: createdOrder.id },
        data: { orderCode: finalCode },
        include: {
          branch: { select: { id: true, name: true, phone: true } },
          city: { select: { id: true, name: true } },
          items: true,
        },
      });
    });

    return created({ order });
  } catch (err) {
    if (err instanceof Error && err.message.includes('currently unavailable')) {
      return badRequest(err.message);
    }
    return handleApiError(err);
  }
}
