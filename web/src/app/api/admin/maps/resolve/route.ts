import { NextRequest } from 'next/server';
import { z } from 'zod';
import { UserRole } from '@prisma/client';
import { requireAuth } from '@/lib/auth';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import {
  extractCoordsFromMapsUrl,
  extractPlaceNameFromMapsUrl,
  forwardGeocodeAddress,
  isAllowedGoogleMapsUrl,
} from '@/lib/geo';

const resolveSchema = z.object({
  url: z.string().url(),
});

export async function POST(req: NextRequest) {
  try {
    await requireAuth(req, [UserRole.MAIN_ADMIN]);
    const body = await req.json();
    const { url } = resolveSchema.parse(body);

    if (!isAllowedGoogleMapsUrl(url)) {
      return badRequest('Please paste a valid Google Maps share link.');
    }

    const directCoords = extractCoordsFromMapsUrl(url);
    if (directCoords) {
      return ok({ ...directCoords, resolvedUrl: url });
    }

    let currentUrl = url;
    for (let hop = 0; hop < 5; hop++) {
      const res = await fetch(currentUrl, {
        method: 'GET',
        redirect: 'manual',
        headers: {
          'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      });

      const location = res.headers.get('location');
      if (location) {
        const nextUrl = new URL(location, currentUrl).toString();
        if (!isAllowedGoogleMapsUrl(nextUrl)) {
          return badRequest('Redirected outside Google Maps.');
        }
        const coords = extractCoordsFromMapsUrl(nextUrl);
        if (coords) {
          return ok({ ...coords, resolvedUrl: nextUrl });
        }
        currentUrl = nextUrl;
        continue;
      }

      const html = await res.text();
      const bodyCoords = extractCoordsFromMapsUrl(html, { fromHtml: true });
      if (bodyCoords) {
        return ok({ ...bodyCoords, resolvedUrl: currentUrl });
      }
      break;
    }

    const placeName = extractPlaceNameFromMapsUrl(currentUrl);
    if (placeName) {
      const placeCoords = await forwardGeocodeAddress(placeName);
      if (placeCoords) {
        return ok({ ...placeCoords, resolvedUrl: currentUrl });
      }
    }

    return badRequest(
      'Could not extract coordinates from this link. Please open the pin in Google Maps and copy the full URL, or enter Latitude & Longitude directly.'
    );
  } catch (err) {
    return handleApiError(err);
  }
}
