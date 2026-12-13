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
  return NextResponse.redirect(url.toString());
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
