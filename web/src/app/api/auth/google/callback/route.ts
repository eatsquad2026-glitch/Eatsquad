import { NextRequest, NextResponse } from 'next/server';
import { UserRole } from '@prisma/client';
import { prisma } from '@/lib/prisma';
import { signAuthToken } from '@/lib/auth';

function getOrigin(req: NextRequest): string {
  const proto = req.headers.get('x-forwarded-proto') || req.nextUrl.protocol.replace(':', '');
  const host = req.headers.get('x-forwarded-host') || req.headers.get('host') || req.nextUrl.host;
  return `${proto}://${host}`;
}

function redirectToApp(params: Record<string, string>) {
  const url = new URL('eatsquad://auth');
  for (const [key, value] of Object.entries(params)) {
    url.searchParams.set(key, value);
  }
  const deepLink = url.toString();
  const safeHref = deepLink.replace(/"/g, '&quot;');
  const html = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Returning to EatSquad...</title>
  <style>
    body { margin:0; min-height:100vh; display:flex; align-items:center; justify-content:center; background:#0A0B0E; color:#fff; font-family:system-ui,-apple-system,sans-serif; padding:24px; text-align:center; }
    .card { max-width:340px; width:100%; background:#14171E; border:1px solid #232834; border-radius:20px; padding:28px 20px; }
    h2 { margin:0 0 8px; font-size:20px; }
    p { margin:0 0 20px; color:#9CA3AF; font-size:14px; }
    a { display:inline-block; background:#FACC15; color:#0A0B0E; text-decoration:none; font-weight:700; padding:13px 24px; border-radius:999px; font-size:15px; }
  </style>
</head>
<body>
  <div class="card">
    <h2>Opening EatSquad...</h2>
    <p>Tap below if the app does not open automatically.</p>
    <a href="${safeHref}">Open EatSquad App</a>
  </div>
  <script>window.location.replace(${JSON.stringify(deepLink)});</script>
</body>
</html>`;

  return new NextResponse(html, {
    status: 200,
    headers: { 'Content-Type': 'text/html; charset=utf-8' },
  });
}

interface GoogleUserInfo {
  sub: string;
  email: string;
  email_verified?: boolean;
  name?: string;
}

export async function GET(req: NextRequest) {
  const error = req.nextUrl.searchParams.get('error');
  if (error) {
    return redirectToApp({ error: 'Google sign-in was cancelled or denied.' });
  }

  const code = req.nextUrl.searchParams.get('code');
  if (!code) {
    return redirectToApp({ error: 'Missing Google authorization code.' });
  }

  const clientId = process.env.GOOGLE_CLIENT_ID?.trim();
  const clientSecret = process.env.GOOGLE_CLIENT_SECRET?.trim();
  if (!clientId || !clientSecret) {
    return redirectToApp({ error: 'Server Google OAuth credentials are not configured.' });
  }

  try {
    const origin = getOrigin(req);
    const redirectUri = `${origin}/api/auth/google/callback`;

    const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        code,
        client_id: clientId,
        client_secret: clientSecret,
        redirect_uri: redirectUri,
        grant_type: 'authorization_code',
      }),
    });

    if (!tokenRes.ok) {
      return redirectToApp({ error: 'Failed to exchange Google authorization code.' });
    }

    const tokenData = (await tokenRes.json()) as { access_token?: string };
    if (!tokenData.access_token) {
      return redirectToApp({ error: 'Google did not return an access token.' });
    }

    const userRes = await fetch('https://openidconnect.googleapis.com/v1/userinfo', {
      headers: { Authorization: `Bearer ${tokenData.access_token}` },
    });
    if (!userRes.ok) {
      return redirectToApp({ error: 'Failed to fetch Google profile.' });
    }

    const info = (await userRes.json()) as GoogleUserInfo;
    if (!info.email || !info.sub) {
      return redirectToApp({ error: 'Google account is missing email.' });
    }

    const normalizedEmail = info.email.toLowerCase().trim();
    let user = await prisma.user.findUnique({ where: { email: normalizedEmail } });

    if (user && (!user.isActive || user.deletedAt)) {
      return redirectToApp({ error: 'Your account has been deactivated.' });
    }

    if (!user) {
      user = await prisma.user.create({
        data: {
          name: info.name?.trim() || normalizedEmail.split('@')[0],
          email: normalizedEmail,
          googleId: info.sub,
          role: UserRole.CUSTOMER,
          emailVerified: true,
          emailVerifiedAt: new Date(),
        },
      });
    } else if (!user.googleId) {
      user = await prisma.user.update({
        where: { id: user.id },
        data: {
          googleId: info.sub,
          emailVerified: true,
          emailVerifiedAt: user.emailVerifiedAt ?? new Date(),
        },
      });
    }

    const token = await signAuthToken({
      sub: user.id,
      role: user.role,
      branchId: user.branchId ?? null,
    });

    return redirectToApp({ token });
  } catch {
    return redirectToApp({ error: 'Google sign-in failed. Please try again.' });
  }
}
