import { NextRequest } from 'next/server';
import crypto from 'crypto';
import { UserRole } from '@prisma/client';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import { requireAuth } from '@/lib/auth';

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN, UserRole.BRANCH_ADMIN]);

    const cloudName = process.env.CLOUDINARY_CLOUD_NAME;
    const apiKey = process.env.CLOUDINARY_API_KEY;
    const apiSecret = process.env.CLOUDINARY_API_SECRET;

    if (!cloudName || !apiKey || !apiSecret) {
      return badRequest(
        'Cloudinary is not configured yet. Set CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET or paste an image URL directly.'
      );
    }

    const formData = await req.formData();
    const file = formData.get('file') as File | null;
    const rawFolder = (formData.get('folder') as string | null) || 'eatsquad';
    const folder = rawFolder.replace(/[^a-zA-Z0-9/_-]/g, '') || 'eatsquad';

    if (!file) {
      return badRequest('No image file provided');
    }

    if (!file.type.startsWith('image/')) {
      return badRequest('Only image files (JPG, PNG, WEBP) are allowed');
    }

    if (file.size > 8 * 1024 * 1024) {
      return badRequest('Image file size must be under 8 MB');
    }

    const timestamp = Math.floor(Date.now() / 1000).toString();
    const signaturePayload = `folder=${folder}&timestamp=${timestamp}${apiSecret}`;
    const signature = crypto.createHash('sha1').update(signaturePayload).digest('hex');

    const uploadForm = new FormData();
    uploadForm.append('file', file);
    uploadForm.append('api_key', apiKey);
    uploadForm.append('timestamp', timestamp);
    uploadForm.append('folder', folder);
    uploadForm.append('signature', signature);

    const res = await fetch(`https://api.cloudinary.com/v1_1/${cloudName}/image/upload`, {
      method: 'POST',
      body: uploadForm,
    });

    if (!res.ok) {
      const errText = await res.text();
      console.error('Cloudinary upload error:', errText);
      return badRequest('Image upload failed');
    }

    const result = (await res.json()) as { secure_url: string; public_id: string };
    const transform = folder.includes('offers')
      ? 'f_auto,q_auto:good,w_1200,c_limit'
      : 'f_auto,q_auto:eco,w_640,c_limit';
    const optimizedUrl = result.secure_url.includes('/upload/')
      ? result.secure_url.replace('/upload/', `/upload/${transform}/`)
      : result.secure_url;
    return ok({ url: optimizedUrl, publicId: result.public_id });
  } catch (err) {
    return handleApiError(err);
  }
}
