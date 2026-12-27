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
  subtotal?: number;
  deliveryCharge?: number;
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
  const divider = '━━━━━━━━━━━━━━━━━━';
  const itemsTotal = order.subtotal ?? order.items.reduce((s, i) => s + i.lineTotal, 0);
  const deliveryFee =
    order.deliveryCharge ?? Math.max(0, order.totalAmount - itemsTotal);

  return [
    `*EATSQUAD ORDER — ${order.orderCode}*`,
    divider,
    `Branch   : ${order.branchName}`,
    `Customer : ${order.customerName} (${order.contactPhone})`,
    `Address  : ${order.deliveryAddress}`,
    parsed.mapPin ? `Map Pin  : ${parsed.mapPin}` : null,
    parsed.cleanNotes ? `Note     : ${parsed.cleanNotes}` : null,
    '',
    '*ORDER ITEMS*',
    ...order.items.map(
      (i) => `• ${i.itemName} × ${i.quantity}  —  ₹${i.lineTotal}`
    ),
    '',
    '*BILL SUMMARY*',
    `Subtotal : ₹${itemsTotal}`,
    `Delivery : ₹${deliveryFee}`,
    `*Total   : ₹${order.totalAmount}*`,
    `Payment  : ${parsed.payMode || 'Pay on Delivery (Cash / UPI)'}`,
    divider,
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
    subtotal?: number;
    deliveryCharge?: number;
    totalAmount: number;
    items: { itemName: string; quantity: number; lineTotal: number }[];
  }[];
  whatsappTarget?: string | null;
}

export function formatGroupedWhatsAppMessage(payload: GroupedWhatsAppOrderPayload): string {
  const grandTotal = payload.orders.reduce((sum, o) => sum + o.totalAmount, 0);
  const parsed = parseDeliveryInstructions(payload.deliveryInstructions);
  const divider = '━━━━━━━━━━━━━━━━━━';

  const lines: (string | null)[] = [
    `*EATSQUAD COMBINED ORDER — ${payload.groupCode}*`,
    `${payload.orders.length} Hotels Combined`,
    divider,
    `Customer : ${payload.customerName} (${payload.contactPhone})`,
    `Address  : ${payload.deliveryAddress}`,
    parsed.mapPin ? `Map Pin  : ${parsed.mapPin}` : null,
    parsed.cleanNotes ? `Note     : ${parsed.cleanNotes}` : null,
  ];

  payload.orders.forEach((o, idx) => {
    const itemsTotal = o.subtotal ?? o.items.reduce((s, i) => s + i.lineTotal, 0);
    const deliveryFee = o.deliveryCharge ?? Math.max(0, o.totalAmount - itemsTotal);
    lines.push('');
    lines.push(`*${idx + 1}. ${o.branchName} (${o.orderCode})*`);
    for (const i of o.items) {
      lines.push(`• ${i.itemName} × ${i.quantity}  —  ₹${i.lineTotal}`);
    }
    lines.push(
      `Subtotal: ₹${itemsTotal}  |  Delivery: ₹${deliveryFee}  |  *₹${o.totalAmount}*`
    );
  });

  lines.push('');
  lines.push(divider);
  lines.push(`*GRAND TOTAL : ₹${grandTotal}*`);
  lines.push(`Payment      : ${parsed.payMode || 'Pay on Delivery (Cash / UPI)'}`);
  lines.push(divider);
  return lines.filter((l) => l !== null).join('\n');
}

export function formatGroupedWhatsAppShareUrl(payload: GroupedWhatsAppOrderPayload): string {
  const message = formatGroupedWhatsAppMessage(payload);
  const phone = payload.whatsappTarget?.replace(/\D/g, '');
  const base = phone ? `https://wa.me/${phone}` : 'https://wa.me/';
  return `${base}?text=${encodeURIComponent(message)}`;
}
