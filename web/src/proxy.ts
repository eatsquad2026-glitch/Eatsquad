import { NextRequest, NextResponse } from 'next/server';
import { jwtVerify } from 'jose';

const SESSION_COOKIE_NAME = 'eatsquad_session';

function getEdgeJwtSecret(): Uint8Array {
  const secret = process.env.JWT_SECRET ?? process.env.AUTH_SECRET;
  if (!secret) {
    if (process.env.NODE_ENV === 'production') {
      throw new Error('JWT_SECRET or AUTH_SECRET environment variable must be set in production');
    }
    return new TextEncoder().encode('dev-fallback-secret-change-in-production');
  }
  return new TextEncoder().encode(secret);
}

async function readSessionRole(req: NextRequest): Promise<string | null> {
  const token = req.cookies.get(SESSION_COOKIE_NAME)?.value;
  if (!token) return null;

  try {
    const { payload } = await jwtVerify(token, getEdgeJwtSecret());
    return typeof payload.role === 'string' ? payload.role : null;
  } catch {
    return null;
  }
}

export async function proxy(req: NextRequest) {
  const { pathname } = req.nextUrl;
  const role = await readSessionRole(req);

  if (pathname.startsWith('/admin')) {
    if (!role) {
      return NextResponse.redirect(new URL('/login', req.url));
    }
    if (role === 'BRANCH_ADMIN') {
      return NextResponse.redirect(new URL('/branch', req.url));
    }
    if (role !== 'MAIN_ADMIN') {
      return NextResponse.redirect(new URL('/login', req.url));
    }
  }

  if (pathname.startsWith('/branch')) {
    if (!role) {
      return NextResponse.redirect(new URL('/login', req.url));
    }
    if (role === 'MAIN_ADMIN') {
      return NextResponse.redirect(new URL('/admin', req.url));
    }
    if (role !== 'BRANCH_ADMIN') {
      return NextResponse.redirect(new URL('/login', req.url));
    }
  }

  if (pathname === '/login') {
    if (role === 'MAIN_ADMIN') {
      return NextResponse.redirect(new URL('/admin', req.url));
    }
    if (role === 'BRANCH_ADMIN') {
      return NextResponse.redirect(new URL('/branch', req.url));
    }
  }

  return NextResponse.next();
}

export const config = {
  matcher: ['/admin/:path*', '/branch/:path*', '/login'],
};
