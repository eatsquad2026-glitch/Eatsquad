const DEFAULT_GRAPH_VERSION = 'v22.0';
const DEFAULT_OTP_TEMPLATE = 'eatsquad_otp';
const DEFAULT_ORDER_PLACED_TEMPLATE = 'eatsquad_order_placed';
const DEFAULT_ORDER_UPDATE_TEMPLATE = 'eatsquad_order_update';

export function cleanTenDigitIndianPhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 10 && /^[6-9]\d{9}$/.test(digits)) {
    return digits;
  }
  if (
    digits.length === 11 &&
    digits.startsWith('0') &&
    /^[6-9]\d{9}$/.test(digits.slice(1))
  ) {
    return digits.slice(1);
  }
  if (
    digits.length === 12 &&
    digits.startsWith('91') &&
    /^[6-9]\d{9}$/.test(digits.slice(2))
  ) {
    return digits.slice(2);
  }
  return null;
}

export function normalizeIndianPhone(raw: string): string {
  const ten = cleanTenDigitIndianPhone(raw);
  if (ten) return `91${ten}`;
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 10) return `91${digits}`;
  if (digits.startsWith('0') && digits.length === 11) {
    return `91${digits.slice(1)}`;
  }
  return digits;
}

/**
 * Meta strictly rejects template parameters containing newlines, tabs,
 * 4+ consecutive spaces (#132018), or empty strings (#100/#132012).
 */
export function sanitizeTemplateParam(
  raw: string | null | undefined,
  maxLength = 160,
  fallback = '-'
): string {
  const cleaned = (raw ?? '')
    .replace(/[\r\n\t]+/g, ' ')
    .replace(/\s{2,}/g, ' ')
    .trim();
  if (!cleaned) return fallback;
  if (cleaned.length <= maxLength) return cleaned;
  return `${cleaned.slice(0, Math.max(1, maxLength - 3)).trimEnd()}...`;
}

export function summarizeOrderItemsForWhatsApp(
  items: Array<{ itemName: string; quantity: number }>,
  maxLength = 170
): string {
  if (!items || items.length === 0) return 'Food items';
  const parts = items.map(
    (i) => `${sanitizeTemplateParam(i.itemName, 45, 'Item')} x ${i.quantity}`
  );
  const full = parts.join(', ');
  if (full.length <= maxLength) return full;

  let acc = '';
  let included = 0;
  for (const part of parts) {
    const next = acc ? `${acc}, ${part}` : part;
    if (next.length > maxLength - 14 && included > 0) {
      break;
    }
    acc = next;
    included++;
  }
  const remaining = parts.length - included;
  return remaining > 0
    ? sanitizeTemplateParam(`${acc} (+${remaining} more)`, maxLength)
    : sanitizeTemplateParam(acc, maxLength);
}

function getWhatsAppConfig() {
  const phoneNumberId = process.env.WHATSAPP_PHONE_NUMBER_ID?.trim();
  const token = process.env.WHATSAPP_TOKEN?.trim();
  const graphVersion =
    process.env.WHATSAPP_GRAPH_VERSION?.trim() || DEFAULT_GRAPH_VERSION;
  if (!phoneNumberId || !token) return null;
  return { phoneNumberId, token, graphVersion };
}

export function isWhatsAppConfigured(): boolean {
  return getWhatsAppConfig() !== null;
}

export interface GraphCallResult {
  ok: boolean;
  status?: number;
  metaCode?: number;
  metaMessage?: string;
}

async function callGraphApiDetailed(
  payload: Record<string, unknown>
): Promise<GraphCallResult> {
  const cfg = getWhatsAppConfig();
  if (!cfg) {
    return {
      ok: false,
      metaMessage: 'WhatsApp Cloud API credentials are not configured.',
    };
  }

  try {
    const res = await fetch(
      `https://graph.facebook.com/${cfg.graphVersion}/${cfg.phoneNumberId}/messages`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${cfg.token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(payload),
        signal: AbortSignal.timeout(8000),
      }
    );

    if (!res.ok) {
      const errText = await res.text().catch(() => '');
      let metaCode: number | undefined;
      let metaMessage: string | undefined;
      try {
        const parsed = JSON.parse(errText) as {
          error?: { code?: number; message?: string };
        };
        metaCode = parsed.error?.code;
        metaMessage = parsed.error?.message;
      } catch {
        metaMessage = errText.slice(0, 200);
      }
      console.error(
        'WhatsApp Cloud API error:',
        res.status,
        metaCode,
        metaMessage
      );
      return {
        ok: false,
        status: res.status,
        metaCode,
        metaMessage: metaMessage || `WhatsApp API error (${res.status})`,
      };
    }

    return { ok: true, status: res.status };
  } catch (err) {
    const msg =
      err instanceof Error ? err.message : 'Network error calling WhatsApp API';
    console.error('WhatsApp Cloud API request failed:', msg);
    return { ok: false, metaMessage: msg };
  }
}

async function sendUtilityBodyTemplateWithFallback(params: {
  to: string;
  templateName: string;
  configuredLang?: string;
  bodyParameters: string[];
  fallbackText: string;
}): Promise<boolean> {
  const langCandidates = Array.from(
    new Set([params.configuredLang, 'en_US', 'en', 'en_GB'].filter(Boolean))
  ) as string[];

  let lastResult: GraphCallResult = { ok: false };

  for (const lang of langCandidates) {
    const res = await callGraphApiDetailed({
      messaging_product: 'whatsapp',
      to: params.to,
      type: 'template',
      template: {
        name: params.templateName,
        language: { code: lang },
        components: [
          {
            type: 'body',
            parameters: params.bodyParameters.map((text) => ({
              type: 'text',
              text,
            })),
          },
        ],
      },
    });
    if (res.ok) return true;
    lastResult = res;

    // 132001 = template does not exist in this language or is still PENDING review
    if (res.metaCode === 132001) {
      continue;
    }
    break;
  }

  // Fallback to plain text if template is still in Meta review queue (works inside any open 24h chat window)
  if (lastResult.metaCode === 132001) {
    return sendWhatsAppText(params.to, params.fallbackText);
  }

  return false;
}

export async function sendWhatsAppText(
  toRaw: string,
  body: string
): Promise<boolean> {
  const to = normalizeIndianPhone(toRaw);
  if (!to) return false;

  const res = await callGraphApiDetailed({
    messaging_product: 'whatsapp',
    to,
    type: 'text',
    text: { body },
  });
  return res.ok;
}

export async function sendWhatsAppOtpDetailed(
  toRaw: string,
  otpCode: string
): Promise<GraphCallResult> {
  const to = normalizeIndianPhone(toRaw);
  if (!to) {
    return { ok: false, metaMessage: 'Invalid phone number.' };
  }

  const templateName =
    process.env.WHATSAPP_OTP_TEMPLATE?.trim() || DEFAULT_OTP_TEMPLATE;

  if (templateName) {
    const configuredLang = process.env.WHATSAPP_OTP_TEMPLATE_LANG?.trim();
    const langCandidates = Array.from(
      new Set([configuredLang, 'en_US', 'en', 'en_GB'].filter(Boolean))
    ) as string[];

    let lastResult: GraphCallResult = { ok: false };

    for (const lang of langCandidates) {
      const authPayload = {
        messaging_product: 'whatsapp',
        to,
        type: 'template',
        template: {
          name: templateName,
          language: { code: lang },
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
      };

      const res = await callGraphApiDetailed(authPayload);
      if (res.ok) return res;
      lastResult = res;

      if (res.metaCode === 132001) {
        continue;
      }

      if (
        res.metaCode === 132000 ||
        res.metaCode === 132012 ||
        res.metaCode === 132018
      ) {
        const bodyOnlyRes = await callGraphApiDetailed({
          messaging_product: 'whatsapp',
          to,
          type: 'template',
          template: {
            name: templateName,
            language: { code: lang },
            components: [
              {
                type: 'body',
                parameters: [{ type: 'text', text: otpCode }],
              },
            ],
          },
        });
        if (bodyOnlyRes.ok) return bodyOnlyRes;
        lastResult = bodyOnlyRes;
        if (bodyOnlyRes.metaCode === 132001) {
          continue;
        }
      }

      break;
    }

    if (lastResult.metaCode === 132001) {
      const textFallback = await callGraphApiDetailed({
        messaging_product: 'whatsapp',
        to,
        type: 'text',
        text: {
          body: `*${otpCode}* is your EatSquad verification code. It expires in 10 minutes. Do not share this code with anyone.`,
        },
      });
      if (textFallback.ok) return textFallback;
    }

    return lastResult;
  }

  return callGraphApiDetailed({
    messaging_product: 'whatsapp',
    to,
    type: 'text',
    text: {
      body: `Your EatSquad verification code is ${otpCode}. It expires in 10 minutes. Do not share this code with anyone.`,
    },
  });
}

export async function sendWhatsAppOtp(
  toRaw: string,
  otpCode: string
): Promise<boolean> {
  const res = await sendWhatsAppOtpDetailed(toRaw, otpCode);
  return res.ok;
}

/**
 * Sent when customer places an order (`PLACED` — awaiting restaurant/admin confirmation).
 * Uses Meta UTILITY template `eatsquad_order_placed` (5 body params).
 */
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

  const p1Name = sanitizeTemplateParam(params.customerName, 50, 'Customer');
  const p2Code = sanitizeTemplateParam(params.orderCode, 30, 'Order');
  const p3Branch = sanitizeTemplateParam(params.branchSummary, 90, 'EatSquad');
  const p4Items = sanitizeTemplateParam(params.itemsSummary, 170, 'Food items');
  const p5Total = String(Math.max(0, Math.round(params.totalAmount)));

  const templateName =
    process.env.WHATSAPP_ORDER_TEMPLATE?.trim() ||
    DEFAULT_ORDER_PLACED_TEMPLATE;

  const fallbackText = [
    `*EatSquad Order Request Received*`,
    `Hello ${p1Name}, your EatSquad order request *${p2Code}* for *${p3Branch}* has been received.`,
    ``,
    `*Items:* ${p4Items}`,
    `*Estimated Total:* Rs. ${p5Total}`,
    ``,
    `Your order is currently pending restaurant confirmation. You will receive an update once it is confirmed.`,
  ].join('\n');

  return sendUtilityBodyTemplateWithFallback({
    to,
    templateName,
    configuredLang: process.env.WHATSAPP_ORDER_TEMPLATE_LANG?.trim(),
    bodyParameters: [p1Name, p2Code, p3Branch, p4Items, p5Total],
    fallbackText,
  });
}

/**
 * Sent on key order milestones (`CONFIRMED`, `OUT_FOR_DELIVERY`, `DELIVERED`, `CANCELLED`/`REJECTED`, or bill revision).
 * Uses Meta UTILITY template `eatsquad_order_update` (6 body params).
 */
export async function sendWhatsAppOrderStatusUpdate(params: {
  to: string;
  customerName: string;
  orderCode: string;
  branchName: string;
  statusLabel: string;
  totalAmount: number;
  note: string;
}): Promise<boolean> {
  const to = normalizeIndianPhone(params.to);
  if (!to) return false;

  const p1Name = sanitizeTemplateParam(params.customerName, 50, 'Customer');
  const p2Code = sanitizeTemplateParam(params.orderCode, 30, 'Order');
  const p3Branch = sanitizeTemplateParam(params.branchName, 80, 'EatSquad');
  const p4Status = sanitizeTemplateParam(params.statusLabel, 60, 'Updated');
  const p5Total = String(Math.max(0, Math.round(params.totalAmount)));
  const p6Note = sanitizeTemplateParam(
    params.note,
    170,
    'Your order status has been updated.'
  );

  const templateName =
    process.env.WHATSAPP_ORDER_UPDATE_TEMPLATE?.trim() ||
    DEFAULT_ORDER_UPDATE_TEMPLATE;

  const fallbackText = [
    `*EatSquad Order Update (${p2Code})*`,
    `Hello ${p1Name}, there is an update for your EatSquad order *${p2Code}* from *${p3Branch}*.`,
    ``,
    `*Order Status:* ${p4Status}`,
    `*Total Payable:* Rs. ${p5Total}`,
    `*Note:* ${p6Note}`,
  ].join('\n');

  return sendUtilityBodyTemplateWithFallback({
    to,
    templateName,
    configuredLang: process.env.WHATSAPP_ORDER_TEMPLATE_LANG?.trim(),
    bodyParameters: [p1Name, p2Code, p3Branch, p4Status, p5Total, p6Note],
    fallbackText,
  });
}

export function buildStatusMilestoneNotification(params: {
  nextStatus: string;
  paymentStatus?: string;
  reason?: string | null;
  subtotal?: number;
  deliveryCharge?: number;
  priceWasEdited?: boolean;
}): { statusLabel: string; note: string; zeroOutTotal?: boolean } | null {
  switch (params.nextStatus) {
    case 'CONFIRMED': {
      const priceHint =
        params.priceWasEdited &&
        params.subtotal !== undefined &&
        params.deliveryCharge !== undefined
          ? ` Confirmed bill: Items Rs. ${params.subtotal} + Delivery Rs. ${params.deliveryCharge}.`
          : '';
      return {
        statusLabel: 'Confirmed & Preparing',
        note: `Your order has been confirmed by the restaurant and is being prepared.${priceHint}`,
      };
    }
    case 'OUT_FOR_DELIVERY':
      return {
        statusLabel: 'Out for Delivery',
        note:
          params.paymentStatus === 'COLLECTED'
            ? 'Your delivery partner is on the way to your delivery location.'
            : 'Your delivery partner is on the way. Please keep payment ready on delivery.',
      };
    case 'DELIVERED':
      return {
        statusLabel: 'Delivered',
        note: 'Your order has been delivered to your address.',
      };
    case 'REJECTED':
    case 'CANCELLED': {
      const cleanReason = sanitizeTemplateParam(
        params.reason,
        120,
        'Unable to fulfill this order right now'
      );
      return {
        statusLabel: 'Cancelled',
        note: `Reason - ${cleanReason}.`,
        zeroOutTotal: true,
      };
    }
    default:
      // Skip intermediate kitchen clicks (PREPARING, READY_FOR_DELIVERY) to avoid spamming customer's WhatsApp
      return null;
  }
}
