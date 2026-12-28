import { NextRequest } from 'next/server';
import { z } from 'zod';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import {
  extractCoordsFromMapsUrl,
  extractPlaceNameFromMapsUrl,
  forwardGeocodeAddress,
  isAllowedGoogleMapsUrl,
  reverseGeocodeCoords,
} from '@/lib/geo';

const resolveSchema = z.object({
  rawText: z.string().min(6).max(1000),
});

function extractFirstUrl(text: string): string | null {
  const match = text.match(/https?:\/\/[^\s"'<>]+/i);
  return match ? match[0] : null;
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { rawText } = resolveSchema.parse(body);

    // Support direct "lat, lng" paste as well as WhatsApp messages containing a Google Maps link
    const rawCoordsMatch = rawText
      .trim()
      .match(/^(-?\d{1,2}\.\d{3,})\s*,\s*(-?\d{1,3}\.\d{3,})$/);
    if (rawCoordsMatch) {
      const lat = Number(rawCoordsMatch[1]);
      const lng = Number(rawCoordsMatch[2]);
      if (
        Number.isFinite(lat) &&
        Number.isFinite(lng) &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180
      ) {
        const geo = await reverseGeocodeCoords(lat, lng);
        return ok(geo);
      }
    }

    const url = extractFirstUrl(rawText.trim());
    if (!url || !isAllowedGoogleMapsUrl(url)) {
      return badRequest(
        'Please paste a valid Google Maps share link (e.g. https://maps.app.goo.gl/...) or coordinates.'
      );
    }

    const directCoords = extractCoordsFromMapsUrl(url);
    if (directCoords) {
      const geo = await reverseGeocodeCoords(
        directCoords.latitude,
        directCoords.longitude
      );
      return ok({ ...geo, resolvedUrl: url });
    }

    let currentUrl = url;
    for (let hop = 0; hop < 5; hop++) {
      let res: Response;
      try {
        res = await fetch(currentUrl, {
          method: 'GET',
          redirect: 'manual',
          headers: {
            'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
          },
          signal: AbortSignal.timeout(6000),
        });
      } catch {
        return badRequest(
          'Could not reach Google Maps right now. Please try pasting the full link or coordinates.'
        );
      }

      const location = res.headers.get('location');
      if (location) {
        const nextUrl = new URL(location, currentUrl).toString();
        if (!isAllowedGoogleMapsUrl(nextUrl)) {
          return badRequest('Redirected outside Google Maps.');
        }
        const coords = extractCoordsFromMapsUrl(nextUrl);
        if (coords) {
          const geo = await reverseGeocodeCoords(
            coords.latitude,
            coords.longitude
          );
          return ok({ ...geo, resolvedUrl: nextUrl });
        }
        currentUrl = nextUrl;
        continue;
      }

      const html = await res.text();
      const bodyCoords = extractCoordsFromMapsUrl(html, { fromHtml: true });
      if (bodyCoords) {
        const geo = await reverseGeocodeCoords(
          bodyCoords.latitude,
          bodyCoords.longitude
        );
        return ok({ ...geo, resolvedUrl: currentUrl });
      }
      break;
    }

    // Fallback: if Google redirected to /maps/place/<address>/ without coordinates, geocode that address
    const placeName = extractPlaceNameFromMapsUrl(currentUrl);
    if (placeName) {
      const placeCoords = await forwardGeocodeAddress(placeName);
      if (placeCoords) {
        return ok({
          addressLine: placeName,
          landmark: placeName.split(',')[0]?.trim() ?? '',
          mapsUrl: currentUrl,
          latitude: placeCoords.latitude,
          longitude: placeCoords.longitude,
          resolvedUrl: currentUrl,
        });
      }
    }

    return badRequest(
      'Could not extract coordinates from this link. Open the pin in Google Maps and share/copy the link again.'
    );
  } catch (err) {
    return handleApiError(err);
  }
}
