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

export function formatWhatsAppShareUrl(order: {
  orderCode: string;
  branchName: string;
  customerName: string;
  contactPhone: string;
  deliveryAddress: string;
  deliveryInstructions?: string | null;
  totalAmount: number;
  items: { itemName: string; quantity: number; lineTotal: number }[];
  whatsappTarget?: string | null;
}): string {
  const lines = [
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

  const phone = order.whatsappTarget?.replace(/\D/g, '');
  const base = phone ? `https://wa.me/${phone}` : 'https://wa.me/';
  return `${base}?text=${encodeURIComponent(lines)}`;
}
