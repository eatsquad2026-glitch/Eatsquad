import { NextResponse } from 'next/server';
import { ZodError } from 'zod';

export function ok<T>(data: T, status = 200) {
  return NextResponse.json({ success: true, data }, { status });
}

export function created<T>(data: T) {
  return NextResponse.json({ success: true, data }, { status: 201 });
}

export function badRequest(message: string, details?: unknown) {
  return NextResponse.json({ success: false, error: message, details }, { status: 400 });
}

export function unauthorized(message = 'Authentication required') {
  return NextResponse.json({ success: false, error: message }, { status: 401 });
}

export function forbidden(message = 'You do not have permission to perform this action') {
  return NextResponse.json({ success: false, error: message }, { status: 403 });
}

export function notFound(message = 'Resource not found') {
  return NextResponse.json({ success: false, error: message }, { status: 404 });
}

export function handleApiError(err: unknown) {
  if (err instanceof ZodError) {
    return badRequest('Validation failed', err.flatten().fieldErrors);
  }
  if (err instanceof Error && 'statusCode' in err) {
    const statusCode = (err as Error & { statusCode: number }).statusCode;
    return NextResponse.json({ success: false, error: err.message }, { status: statusCode });
  }
  console.error('API Error:', err);
  return NextResponse.json({ success: false, error: 'Internal server error' }, { status: 500 });
}

export class HttpError extends Error {
  statusCode: number;
  constructor(statusCode: number, message: string) {
    super(message);
    this.statusCode = statusCode;
  }
}
