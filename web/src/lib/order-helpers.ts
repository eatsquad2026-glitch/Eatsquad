import { OrderStatus } from '@prisma/client';

export function formatOrderCode(orderNumber: number): string {
  return `ES-${1000 + orderNumber}`;
}

export const ORDER_TRANSITIONS: Record<OrderStatus, OrderStatus[]> = {
  PLACED: [OrderStatus.CONFIRMED, OrderStatus.REJECTED, OrderStatus.CANCELLED],
  CONFIRMED: [OrderStatus.PREPARING, OrderStatus.CANCELLED],
  PREPARING: [OrderStatus.READY_FOR_DELIVERY, OrderStatus.CANCELLED],
  READY_FOR_DELIVERY: [OrderStatus.OUT_FOR_DELIVERY],
  OUT_FOR_DELIVERY: [OrderStatus.DELIVERED],
  DELIVERED: [],
  REJECTED: [],
  CANCELLED: [],
};

export function canTransitionOrder(from: OrderStatus, to: OrderStatus): boolean {
  return ORDER_TRANSITIONS[from]?.includes(to) ?? false;
}

export function getStatusTimestampUpdate(status: OrderStatus): Record<string, Date> {
  const now = new Date();
  switch (status) {
    case OrderStatus.CONFIRMED:
      return { confirmedAt: now };
    case OrderStatus.PREPARING:
      return { preparingAt: now };
    case OrderStatus.READY_FOR_DELIVERY:
      return { readyAt: now };
    case OrderStatus.OUT_FOR_DELIVERY:
      return { outForDeliveryAt: now };
    case OrderStatus.DELIVERED:
      return { deliveredAt: now };
    case OrderStatus.REJECTED:
      return { rejectedAt: now };
    case OrderStatus.CANCELLED:
      return { cancelledAt: now };
    default:
      return {};
  }
}

export function buildWhatsAppOrderMessage(order: {
  orderCode: string;
  branchName: string;
  customerName: string;
  contactPhone: string;
  deliveryAddress: string;
  deliveryInstructions?: string | null;
  totalAmount: number;
  items: { itemName: string; quantity: number; lineTotal: number }[];
}): string {
  const itemLines = order.items
    .map((item) => `• ${item.itemName} × ${item.quantity} (₹${item.lineTotal})`)
    .join('\n');

  return [
    `*EATSQUAD ORDER ${order.orderCode}*`,
    `Branch: ${order.branchName}`,
    `Customer: ${order.customerName} (${order.contactPhone})`,
    `Address: ${order.deliveryAddress}`,
    order.deliveryInstructions ? `Note: ${order.deliveryInstructions}` : null,
    ``,
    `*Items:*`,
    itemLines,
    ``,
    `*Total (COD): ₹${order.totalAmount}*`,
  ]
    .filter((line) => line !== null)
    .join('\n');
}
