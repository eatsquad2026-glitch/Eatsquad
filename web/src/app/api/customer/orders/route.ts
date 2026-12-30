import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { ok, created, badRequest, forbidden, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';
import { formatOrderCode } from '@/lib/order-helpers';
import {
  calculatePerKmDeliveryFee,
  haversineDistanceKm,
  isBranchCurrentlyOpen,
} from '@/lib/geo';
import {
  isWhatsAppConfigured,
  sendWhatsAppOrderConfirmation,
  summarizeOrderItemsForWhatsApp,
} from '@/lib/whatsapp';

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

const orderItemSchema = z.object({
  menuItemId: z.string().min(1),
  quantity: z.number().int().min(1).max(50),
});

const singleOrderSchema = z.object({
  branchId: z.string().min(1),
  cityId: z.string().min(1),
  deliveryAddress: z.string().min(5).max(400),
  contactPhone: z.string().min(8).max(20),
  deliveryInstructions: z.string().max(600).optional().nullable(),
  lat: z.number().finite().min(-90).max(90).optional().nullable(),
  lng: z.number().finite().min(-180).max(180).optional().nullable(),
  items: z.array(orderItemSchema).min(1),
});

const batchOrderSchema = z.object({
  deliveryAddress: z.string().min(5).max(400),
  contactPhone: z.string().min(8).max(20),
  deliveryInstructions: z.string().max(600).optional().nullable(),
  lat: z.number().finite().min(-90).max(90).optional().nullable(),
  lng: z.number().finite().min(-180).max(180).optional().nullable(),
  orders: z
    .array(
      z.object({
        branchId: z.string().min(1),
        cityId: z.string().min(1),
        items: z.array(orderItemSchema).min(1),
      })
    )
    .min(1)
    .max(10),
});

export async function POST(req: NextRequest) {
  try {
    const user = await requireAuth(req, [UserRole.CUSTOMER]);
    if (isWhatsAppConfigured() && !user.phoneVerified) {
      return forbidden(
        'Please verify your mobile number via WhatsApp OTP before placing an order.'
      );
    }
    const body = await req.json();

    let deliveryAddress: string;
    let contactPhone: string;
    let deliveryInstructions: string | null;
    let userLat: number | null = null;
    let userLng: number | null = null;
    let requestedOrders: Array<{
      branchId: string;
      cityId: string;
      items: Array<{ menuItemId: string; quantity: number }>;
    }>;

    if (Array.isArray(body?.orders)) {
      const parsed = batchOrderSchema.parse(body);
      deliveryAddress = parsed.deliveryAddress.trim();
      contactPhone = parsed.contactPhone.trim();
      deliveryInstructions = parsed.deliveryInstructions?.trim() ?? null;
      userLat = parsed.lat ?? null;
      userLng = parsed.lng ?? null;
      requestedOrders = parsed.orders;
    } else {
      const parsed = singleOrderSchema.parse(body);
      deliveryAddress = parsed.deliveryAddress.trim();
      contactPhone = parsed.contactPhone.trim();
      deliveryInstructions = parsed.deliveryInstructions?.trim() ?? null;
      userLat = parsed.lat ?? null;
      userLng = parsed.lng ?? null;
      requestedOrders = [
        {
          branchId: parsed.branchId,
          cityId: parsed.cityId,
          items: parsed.items,
        },
      ];
    }

    // Batch-fetch settings, all branches, all cities, and all menuItems in parallel
    const branchIds = [...new Set(requestedOrders.map((o) => o.branchId))];
    const cityIds = [...new Set(requestedOrders.map((o) => o.cityId))];
    const allItemIds = [
      ...new Set(requestedOrders.flatMap((o) => o.items.map((i) => i.menuItemId))),
    ];

    const [settings, branches, cities, dbItems] = await Promise.all([
      prisma.platformSetting.findUnique({ where: { id: 'default' } }),
      prisma.branch.findMany({ where: { id: { in: branchIds } } }),
      prisma.city.findMany({ where: { id: { in: cityIds } } }),
      prisma.menuItem.findMany({
        where: { id: { in: allItemIds }, isActive: true },
      }),
    ]);

    if (settings?.isAppDown) {
      return badRequest(
        settings.appDownMessage?.trim() ||
          'We are temporarily closed for maintenance. Please check back shortly.'
      );
    }

    const minOrder = settings?.minimumOrderAmount ?? 0;
    const branchMap = new Map(branches.map((b) => [b.id, b]));
    const cityMap = new Map(cities.map((c) => [c.id, c]));
    const itemMap = new Map(dbItems.map((i) => [i.id, i]));

    const preparedOrders: Array<{
      branchId: string;
      cityId: string;
      subtotal: number;
      deliveryCharge: number;
      totalAmount: number;
      items: Array<{
        menuItemId: string;
        itemName: string;
        unitPrice: number;
        quantity: number;
        lineTotal: number;
        isVeg: boolean;
      }>;
    }> = [];

    for (const reqOrder of requestedOrders) {
      const branch = branchMap.get(reqOrder.branchId);
      const city = cityMap.get(reqOrder.cityId);

      if (!branch || !branch.isServiceActive) {
        return badRequest('Selected restaurant branch is not available');
      }
      const liveIsOpen = isBranchCurrentlyOpen({
        isOpen: branch.isOpen,
        isServiceActive: branch.isServiceActive,
        overrideMode: branch.overrideMode,
        openingHours: branch.openingHours,
        closedDays: branch.closedDays,
      });
      if (!liveIsOpen) {
        return badRequest(`${branch.name} is currently closed`);
      }
      if (!city || !city.isActive) {
        return badRequest('Selected delivery city is not active');
      }
      if (branch.cityId !== city.id) {
        return badRequest(`${branch.name} does not serve the selected city`);
      }

      let subtotal = 0;
      const orderItemsData = reqOrder.items.map((requested) => {
        const dbItem = itemMap.get(requested.menuItemId);
        if (!dbItem || dbItem.branchId !== branch.id) {
          throw new Error(`Invalid menu item for ${branch.name}`);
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

      if (subtotal < minOrder) {
        return badRequest(`Minimum order amount for ${branch.name} is ₹${minOrder}`);
      }

      const perKmRate =
        branch.perKmCharge || city.deliveryCharge || settings?.defaultDeliveryCharge || 20;
      const hasBothCoords =
        userLat !== null &&
        userLng !== null &&
        Number.isFinite(userLat) &&
        Number.isFinite(userLng) &&
        branch.latitude !== null &&
        branch.longitude !== null &&
        Number.isFinite(branch.latitude) &&
        Number.isFinite(branch.longitude);
      const deliveryCharge = hasBothCoords
        ? calculatePerKmDeliveryFee(
            haversineDistanceKm(
              userLat!,
              userLng!,
              branch.latitude!,
              branch.longitude!
            ),
            perKmRate
          )
        : perKmRate;
      const totalAmount = subtotal + deliveryCharge;

      preparedOrders.push({
        branchId: branch.id,
        cityId: city.id,
        subtotal,
        deliveryCharge,
        totalAmount,
        items: orderItemsData,
      });
    }

    const createdOrders = await prisma.$transaction(
      async (tx) => {
        const isMulti = preparedOrders.length > 1;
        let sharedGroupCode: string | null = null;
        const results = [];
        for (const item of preparedOrders) {
          const createdOrder = await tx.order.create({
            data: {
              orderCode: `TEMP-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
              customerId: user.id,
              branchId: item.branchId,
              cityId: item.cityId,
              deliveryAddress,
              contactPhone,
              deliveryInstructions,
              subtotal: item.subtotal,
              deliveryCharge: item.deliveryCharge,
              totalAmount: item.totalAmount,
              paymentMethod: 'COD',
              items: {
                create: item.items,
              },
            },
          });

          const finalCode = formatOrderCode(createdOrder.orderNumber);
          if (isMulti && !sharedGroupCode) {
            sharedGroupCode = `GRP-${1000 + createdOrder.orderNumber}`;
          }
          const updated = await tx.order.update({
            where: { id: createdOrder.id },
            data: {
              orderCode: finalCode,
              ...(sharedGroupCode ? { groupCode: sharedGroupCode } : {}),
            },
            include: {
              branch: { select: { id: true, name: true, phone: true, imageUrl: true } },
              city: { select: { id: true, name: true } },
              items: {
                include: {
                  menuItem: { select: { imageUrl: true } },
                },
              },
            },
          });
          results.push(updated);
        }
        return results;
      },
      { maxWait: 10000, timeout: 25000 }
    );

    // Non-blocking WhatsApp order confirmation (supports single & multi-hotel orders)
    try {
      const isMulti = createdOrders.length > 1;
      const summaryCode = isMulti
        ? (createdOrders[0].groupCode ?? createdOrders[0].orderCode)
        : createdOrders[0].orderCode;
      const branchSummary = isMulti
        ? createdOrders.map((o) => o.branch.name).join(', ')
        : createdOrders[0].branch.name;
      const itemsSummary = summarizeOrderItemsForWhatsApp(
        createdOrders.flatMap((o) =>
          o.items.map((i) => ({ itemName: i.itemName, quantity: i.quantity }))
        )
      );
      const grandTotal = createdOrders.reduce((sum, o) => sum + o.totalAmount, 0);
      // Always notify the verified customer account's WhatsApp number (avoid unsolicited messages to third-party phones)
      const notifyPhone = user.phone?.trim() || contactPhone;

      await sendWhatsAppOrderConfirmation({
        to: notifyPhone,
        customerName: user.name || 'Customer',
        orderCode: summaryCode,
        branchSummary,
        itemsSummary,
        totalAmount: grandTotal,
      });
    } catch (waErr) {
      console.error('WhatsApp notification skipped:', waErr);
    }

    return created({ order: createdOrders[0], orders: createdOrders });
  } catch (err) {
    if (
      err instanceof Error &&
      (err.message.includes('currently unavailable') ||
        err.message.startsWith('Invalid menu item'))
    ) {
      return badRequest(err.message);
    }
    return handleApiError(err);
  }
}
