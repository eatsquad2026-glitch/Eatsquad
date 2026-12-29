const DEFAULT_GRAPH_VERSION = 'v22.0';

export function cleanTenDigitIndianPhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 10 && /^[6-9]\d{9}$/.test(digits)) {
    return digits;
  }
  if (digits.length === 11 && digits.startsWith('0') && /^[6-9]\d{9}$/.test(digits.slice(1))) {
    return digits.slice(1);
  }
  if (digits.length === 12 && digits.startsWith('91') && /^[6-9]\d{9}$/.test(digits.slice(2))) {
    return digits.slice(2);
  }
  return null;
}

export function normalizeIndianPhone(raw: string): string {
  const ten = cleanTenDigitIndianPhone(raw);
  if (ten) return `91${ten}`;
  const digits = raw.replace(/\D/g, '');
  if (digits.length === 10) return `91${digits}`;
  if (digits.startsWith('0') && digits.length === 11) return `91${digits.slice(1)}`;
  return digits;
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

interface GraphCallResult {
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
      console.error('WhatsApp Cloud API error:', res.status, metaCode, metaMessage);
      return {
        ok: false,
        status: res.status,
        metaCode,
        metaMessage: metaMessage || `WhatsApp API error (${res.status})`,
      };
    }

    return { ok: true, status: res.status };
  } catch (err) {
    const msg = err instanceof Error ? err.message : 'Network error calling WhatsApp API';
    console.error('WhatsApp Cloud API request failed:', msg);
    return { ok: false, metaMessage: msg };
  }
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

  const templateName = process.env.WHATSAPP_OTP_TEMPLATE?.trim();
  if (templateName) {
    const configuredLang = process.env.WHATSAPP_OTP_TEMPLATE_LANG?.trim();
    const langCandidates = Array.from(
      new Set([configuredLang, 'en_US', 'en', 'en_GB'].filter(Boolean))
    ) as string[];

    let lastResult: GraphCallResult = { ok: false };

    for (const lang of langCandidates) {
      // 1) Try standard Meta Authentication template (Body {{1}} + Copy Code URL button)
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

      // 132001 = template does not exist in this language translation -> try next language code
      if (res.metaCode === 132001) {
        continue;
      }

      // 132000 / 132012 / 132018 = component/parameter mismatch (e.g. body-only template without button)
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

      // Other errors (auth failure, invalid recipient, rate limit) -> stop retrying languages
      break;
    }

    // If template is still PENDING Meta review (132001), fall back to direct text message
    // (delivers immediately whenever recipient has an open 24h chat window with +91 63837 64108)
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
    const lang = process.env.WHATSAPP_ORDER_TEMPLATE_LANG?.trim() || 'en_US';
    const res = await callGraphApiDetailed({
      messaging_product: 'whatsapp',
      to,
      type: 'template',
      template: {
        name: templateName,
        language: { code: lang },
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
    return res.ok;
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
