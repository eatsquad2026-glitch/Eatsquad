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

export function parseDeliveryInstructions(raw?: string | null): {
  payMode: string | null;
  mapPin: string | null;
  cleanNotes: string | null;
} {
  if (!raw || !raw.trim()) {
    return { payMode: null, mapPin: null, cleanNotes: null };
  }
  const parts = raw
    .split('|')
    .map((p) => p.trim())
    .filter(Boolean);
  let payMode: string | null = null;
  let mapPin: string | null = null;
  const noteParts: string[] = [];

  for (const part of parts) {
    if (part.toLowerCase().startsWith('pay mode:')) {
      payMode = part.slice('pay mode:'.length).trim();
    } else if (part.toLowerCase().startsWith('map pin:')) {
      mapPin = part.slice('map pin:'.length).trim();
    } else {
      noteParts.push(part);
    }
  }

  return {
    payMode,
    mapPin,
    cleanNotes: noteParts.length > 0 ? noteParts.join(' · ') : null,
  };
}

export function formatWhatsAppMessage(order: WhatsAppOrderPayload): string {
  const parsed = parseDeliveryInstructions(order.deliveryInstructions);
  return [
    `*EATSQUAD ORDER ${order.orderCode}*`,
    `Branch: ${order.branchName}`,
    `Customer: ${order.customerName} (${order.contactPhone})`,
    `Address: ${order.deliveryAddress}`,
    parsed.mapPin ? `Map Pin: ${parsed.mapPin}` : null,
    parsed.cleanNotes ? `Note: ${parsed.cleanNotes}` : null,
    '',
    '*Items:*',
    ...order.items.map((i) => `• ${i.itemName} × ${i.quantity} (₹${i.lineTotal})`),
    '',
    `*Pay on Delivery (${parsed.payMode || 'Cash / UPI'}): ₹${order.totalAmount}*`,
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
  const parsed = parseDeliveryInstructions(payload.deliveryInstructions);
  const lines: (string | null)[] = [
    `*EATSQUAD COMBINED ORDER ${payload.groupCode}* (${payload.orders.length} Hotels)`,
    `Customer: ${payload.customerName} (${payload.contactPhone})`,
    `Address: ${payload.deliveryAddress}`,
    parsed.mapPin ? `Map Pin: ${parsed.mapPin}` : null,
    parsed.cleanNotes ? `Note: ${parsed.cleanNotes}` : null,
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
  lines.push(
    `*Total Pay on Delivery (${parsed.payMode || 'Cash / UPI'}): ₹${grandTotal}*`
  );
  return lines.filter((l) => l !== null).join('\n');
}

export function formatGroupedWhatsAppShareUrl(payload: GroupedWhatsAppOrderPayload): string {
  const message = formatGroupedWhatsAppMessage(payload);
  const phone = payload.whatsappTarget?.replace(/\D/g, '');
  const base = phone ? `https://wa.me/${phone}` : 'https://wa.me/';
  return `${base}?text=${encodeURIComponent(message)}`;
}
