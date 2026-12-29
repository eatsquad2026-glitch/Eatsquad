import crypto from 'crypto';
import { NextRequest, NextResponse } from 'next/server';

/**
 * Meta WhatsApp Cloud API Webhook Verification (GET)
 * Callback URL: https://eatsquad.vercel.app/api/webhooks/whatsapp
 */
export async function GET(req: NextRequest) {
  const { searchParams } = new URL(req.url);
  const mode = searchParams.get('hub.mode');
  const token = searchParams.get('hub.verify_token');
  const challenge = searchParams.get('hub.challenge');

  const expectedToken = process.env.WHATSAPP_WEBHOOK_VERIFY_TOKEN?.trim();
  if (!expectedToken) {
    return NextResponse.json(
      { error: 'WHATSAPP_WEBHOOK_VERIFY_TOKEN is not configured' },
      { status: 503 }
    );
  }

  if (mode === 'subscribe' && token === expectedToken && challenge !== null) {
    return new NextResponse(challenge, {
      status: 200,
      headers: { 'Content-Type': 'text/plain; charset=utf-8' },
    });
  }

  return NextResponse.json({ error: 'Webhook verification failed' }, { status: 403 });
}

/**
 * Meta WhatsApp Cloud API Incoming Events & Delivery Statuses (POST)
 */
export async function POST(req: NextRequest) {
  try {
    const rawBody = await req.text();
    const appSecret = process.env.WHATSAPP_APP_SECRET?.trim();

    if (appSecret) {
      const sigHeader = req.headers.get('x-hub-signature-256') ?? '';
      const expectedSig =
        'sha256=' +
        crypto.createHmac('sha256', appSecret).update(rawBody).digest('hex');

      const sigBuf = Buffer.from(sigHeader);
      const expBuf = Buffer.from(expectedSig);
      if (
        sigBuf.length !== expBuf.length ||
        !crypto.timingSafeEqual(sigBuf, expBuf)
      ) {
        return NextResponse.json({ error: 'Invalid signature' }, { status: 401 });
      }
    }

    const payload = JSON.parse(rawBody) as {
      entry?: Array<{
        changes?: Array<{
          value?: {
            statuses?: Array<{
              id?: string;
              status?: string;
              errors?: Array<{ code?: number; title?: string }>;
            }>;
          };
        }>;
      }>;
    };

    for (const entry of payload.entry ?? []) {
      for (const change of entry.changes ?? []) {
        for (const st of change.value?.statuses ?? []) {
          if (st.status === 'failed') {
            console.error(
              'WhatsApp message delivery failed:',
              st.id,
              st.errors
            );
          }
        }
      }
    }

    return NextResponse.json({ received: true }, { status: 200 });
  } catch {
    return NextResponse.json({ received: true }, { status: 200 });
  }
}
