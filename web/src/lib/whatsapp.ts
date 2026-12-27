const GRAPH_VERSION = 'v25.0';

function normalizeIndianPhone(raw: string): string {
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 10) return `91${digits}`;
  if (digits.startsWith('0') && digits.length === 11) return `91${digits.slice(1)}`;
  return digits;
}

function getWhatsAppConfig() {
  const phoneNumberId = process.env.WHATSAPP_PHONE_NUMBER_ID?.trim();
  const token = process.env.WHATSAPP_TOKEN?.trim();
  if (!phoneNumberId || !token) return null;
  return { phoneNumberId, token };
}

async function callGraphApi(payload: Record<string, unknown>): Promise<boolean> {
  const cfg = getWhatsAppConfig();
  if (!cfg) return false;

  const res = await fetch(
    `https://graph.facebook.com/${GRAPH_VERSION}/${cfg.phoneNumberId}/messages`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${cfg.token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(4500),
    }
  );

  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    console.error('WhatsApp Cloud API error:', res.status, errText);
    return false;
  }
  return true;
}

export async function sendWhatsAppText(toRaw: string, body: string): Promise<boolean> {
  const to = normalizeIndianPhone(toRaw);
  if (!to) return false;

  return callGraphApi({
    messaging_product: 'whatsapp',
    to,
    type: 'text',
    text: { body },
  });
}

export async function sendWhatsAppOtp(toRaw: string, otpCode: string): Promise<boolean> {
  const to = normalizeIndianPhone(toRaw);
  if (!to) return false;

  const templateName = process.env.WHATSAPP_OTP_TEMPLATE?.trim();
  if (templateName) {
    return callGraphApi({
      messaging_product: 'whatsapp',
      to,
      type: 'template',
      template: {
        name: templateName,
        language: { code: 'en' },
        components: [
          {
            type: 'body',
            parameters: [{ type: 'text', text: otpCode }],
          },
          {
            type: 'button',
            sub_type: 'url',
            index: '0',
            parameters: [{ type: 'text', text: otpCode }],
          },
        ],
      },
    });
  }

  return sendWhatsAppText(
    to,
    `Your EatSquad verification code is ${otpCode}. Do not share this code with anyone.`
  );
}

export async function sendWhatsAppOrderConfirmation(params: {
  to: string;
  customerName: string;
  orderCode: string;
  branchSummary: string;
  itemsSummary: string;
  totalAmount: number;
}): Promise<boolean> {
  const to = normalizeIndianPhone(params.to);
  if (!to) return false;

  const templateName = process.env.WHATSAPP_ORDER_TEMPLATE?.trim();
  if (templateName) {
    return callGraphApi({
      messaging_product: 'whatsapp',
      to,
      type: 'template',
      template: {
        name: templateName,
        language: { code: 'en' },
        components: [
          {
            type: 'body',
            parameters: [
              { type: 'text', text: params.customerName },
              { type: 'text', text: params.orderCode },
              { type: 'text', text: params.branchSummary },
              { type: 'text', text: params.itemsSummary },
              { type: 'text', text: String(params.totalAmount) },
            ],
          },
        ],
      },
    });
  }

  const text = [
    `*EatSquad Order Confirmed!*`,
    `Hi ${params.customerName}, your order *${params.orderCode}* from *${params.branchSummary}* has been placed.`,
    ``,
    `*Items:* ${params.itemsSummary}`,
    `*Total (COD):* ₹${params.totalAmount}`,
    ``,
    `Thank you for ordering with EatSquad!`,
  ].join('\n');

  return sendWhatsAppText(to, text);
}
