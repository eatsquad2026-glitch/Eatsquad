import crypto from 'crypto';
import { SignJWT, jwtVerify } from 'jose';
import { cookies } from 'next/headers';
import { NextRequest } from 'next/server';
import { UserRole } from '@prisma/client';
import { prisma } from './prisma';
import { HttpError } from './api-response';

export const SESSION_COOKIE_NAME = 'eatsquad_session';

export function getJwtSecret(): Uint8Array {
  const secret = process.env.JWT_SECRET ?? process.env.AUTH_SECRET;
  if (!secret) {
    if (process.env.NODE_ENV === 'production') {
      throw new Error('JWT_SECRET or AUTH_SECRET environment variable must be set in production');
    }
    return new TextEncoder().encode('dev-fallback-secret-change-in-production');
  }
  return new TextEncoder().encode(secret);
}

export interface SessionPayload {
  sub: string;
  role: UserRole;
  branchId: string | null;
}

export async function signAuthToken(payload: SessionPayload): Promise<string> {
  return new SignJWT({ role: payload.role, branchId: payload.branchId })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(payload.sub)
    .setIssuedAt()
    .setExpirationTime('30d')
    .sign(getJwtSecret());
}

export async function verifyAuthToken(token: string): Promise<SessionPayload | null> {
  try {
    const { payload } = await jwtVerify(token, getJwtSecret());
    if (!payload.sub || !payload.role) return null;
    return {
      sub: payload.sub,
      role: payload.role as UserRole,
      branchId: (payload.branchId as string | null) ?? null,
    };
  } catch {
    return null;
  }
}

export async function getAuthenticatedUser(req?: NextRequest) {
  let token: string | undefined;

  if (req) {
    const authHeader = req.headers.get('authorization');
    if (authHeader?.startsWith('Bearer ')) {
      token = authHeader.slice(7).trim();
    } else {
      token = req.cookies.get(SESSION_COOKIE_NAME)?.value;
    }
  } else {
    const cookieStore = await cookies();
    token = cookieStore.get(SESSION_COOKIE_NAME)?.value;
  }

  if (!token) return null;

  const payload = await verifyAuthToken(token);
  if (!payload) return null;

  const user = await prisma.user.findUnique({
    where: { id: payload.sub },
    select: {
      id: true,
      name: true,
      email: true,
      phone: true,
      phoneVerified: true,
      role: true,
      branchId: true,
      isActive: true,
      emailVerified: true,
      deletedAt: true,
      branch: {
        select: {
          id: true,
          name: true,
          isServiceActive: true,
          isOpen: true,
          cityId: true,
        },
      },
    },
  });

  if (!user || !user.isActive || user.deletedAt) {
    return null;
  }

  return user;
}

export async function requireAuth(req: NextRequest, allowedRoles?: UserRole[]) {
  const user = await getAuthenticatedUser(req);
  if (!user) {
    throw new HttpError(401, 'Authentication required');
  }
  if (allowedRoles && !allowedRoles.includes(user.role)) {
    throw new HttpError(403, 'Insufficient permissions');
  }
  return user;
}

export async function requireBranchAdmin(req: NextRequest) {
  const user = await requireAuth(req, [UserRole.BRANCH_ADMIN]);
  if (!user.branchId) {
    throw new HttpError(403, 'No restaurant branch assigned to this account');
  }
  return { ...user, branchId: user.branchId };
}

export function hashPhoneOtp(
  userId: string,
  phone10: string,
  code: string
): string {
  const secret = Buffer.from(getJwtSecret());
  return crypto
    .createHmac('sha256', secret)
    .update(`${userId}:${phone10}:${code}`)
    .digest('hex');
}
