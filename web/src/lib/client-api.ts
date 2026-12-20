export async function apiFetch<T>(url: string, options?: RequestInit): Promise<T> {
  const res = await fetch(url, {
    ...options,
    headers: {
      ...(options?.body instanceof FormData ? {} : { 'Content-Type': 'application/json' }),
      ...(options?.headers ?? {}),
    },
    credentials: 'include',
  });

  const json = await res.json();
  if (!res.ok || !json.success) {
    throw new Error(json.error || 'Request failed');
  }
  return json.data as T;
}

export interface PortalUser {
  id: string;
  name: string;
  email: string;
  phone: string | null;
  role: 'CUSTOMER' | 'MAIN_ADMIN' | 'BRANCH_ADMIN';
  branchId: string | null;
  branch?: {
    id: string;
    name: string;
    isServiceActive: boolean;
    isOpen: boolean;
  } | null;
}

export interface WhatsAppOrderPayload {
  orderCode: string;
  branchName: string;
  customerName: string;
  contactPhone: string;
  deliveryAddress: string;
  deliveryInstructions?: string | null;
  totalAmount: number;
  items: { itemName: string; quantity: number; lineTotal: number }[];
  whatsappTarget?: string | null;
}

export function formatWhatsAppMessage(order: WhatsAppOrderPayload): string {
  return [
    `*EATSQUAD ORDER ${order.orderCode}*`,
    `Branch: ${order.branchName}`,
    `Customer: ${order.customerName} (${order.contactPhone})`,
    `Address: ${order.deliveryAddress}`,
    order.deliveryInstructions ? `Note: ${order.deliveryInstructions}` : null,
    '',
    '*Items:*',
    ...order.items.map((i) => `• ${i.itemName} × ${i.quantity} (₹${i.lineTotal})`),
    '',
    `*Total (COD): ₹${order.totalAmount}*`,
  ]
    .filter((l) => l !== null)
    .join('\n');
}

export function formatWhatsAppShareUrl(order: WhatsAppOrderPayload): string {
  const message = formatWhatsAppMessage(order);
  const phone = order.whatsappTarget?.replace(/\D/g, '');
  const base = phone ? `https://wa.me/${phone}` : 'https://wa.me/';
  return `${base}?text=${encodeURIComponent(message)}`;
}

export interface GroupedWhatsAppOrderPayload {
  groupCode: string;
  customerName: string;
  contactPhone: string;
  deliveryAddress: string;
  deliveryInstructions?: string | null;
  orders: {
    orderCode: string;
    branchName: string;
    totalAmount: number;
    items: { itemName: string; quantity: number; lineTotal: number }[];
  }[];
  whatsappTarget?: string | null;
}

export function formatGroupedWhatsAppMessage(payload: GroupedWhatsAppOrderPayload): string {
  const grandTotal = payload.orders.reduce((sum, o) => sum + o.totalAmount, 0);
  const lines: (string | null)[] = [
    `*EATSQUAD COMBINED ORDER ${payload.groupCode}* (${payload.orders.length} Hotels)`,
    `Customer: ${payload.customerName} (${payload.contactPhone})`,
    `Address: ${payload.deliveryAddress}`,
    payload.deliveryInstructions ? `Note: ${payload.deliveryInstructions}` : null,
  ];

  for (const o of payload.orders) {
    lines.push('');
    lines.push(`*${o.branchName}* (${o.orderCode})`);
    for (const i of o.items) {
      lines.push(`• ${i.itemName} × ${i.quantity} (₹${i.lineTotal})`);
    }
    lines.push(`Subtotal: ₹${o.totalAmount}`);
  }

  lines.push('');
  lines.push(`*Total Payable (COD): ₹${grandTotal}*`);
  return lines.filter((l) => l !== null).join('\n');
}

export function formatGroupedWhatsAppShareUrl(payload: GroupedWhatsAppOrderPayload): string {
  const message = formatGroupedWhatsAppMessage(payload);
  const phone = payload.whatsappTarget?.replace(/\D/g, '');
  const base = phone ? `https://wa.me/${phone}` : 'https://wa.me/';
  return `${base}?text=${encodeURIComponent(message)}`;
}
