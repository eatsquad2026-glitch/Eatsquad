import { NextRequest } from 'next/server';
import { ok, badRequest, handleApiError } from '@/lib/api-response';
import { NominatimAddress, reverseGeocodeCoords } from '@/lib/geo';

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const query = searchParams.get('q')?.trim();

    // Forward place search mode: GET /api/public/geocode?q=...
    if (query && query.length >= 2) {
      try {
        const url = `https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&countrycodes=in&limit=6&q=${encodeURIComponent(
          query
        )}`;
        const res = await fetch(url, {
          headers: {
            'User-Agent': 'EatSquadApp/1.0 (https://eatsquad.org)',
            'Accept-Language': 'en',
          },
          signal: AbortSignal.timeout(3500),
        });
        if (!res.ok) {
          return ok({ results: [] });
        }
        const raw = (await res.json()) as Array<{
          lat?: string;
          lon?: string;
          name?: string;
          display_name?: string;
          address?: NominatimAddress;
        }>;

        const results = raw
          .map((item) => {
            const lat = Number(item.lat);
            const lng = Number(item.lon);
            if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
            const a = item.address;
            const title =
              item.name ||
              a?.road ||
              a?.neighbourhood ||
              a?.suburb ||
              item.display_name?.split(',')[0] ||
              query;
            const subtitleParts = [
              a?.neighbourhood || a?.suburb,
              a?.city || a?.town || a?.village || a?.state_district,
              a?.postcode,
            ].filter(Boolean);
            const subtitle =
              subtitleParts.length > 0
                ? subtitleParts.join(', ')
                : item.display_name ?? '';
            return {
              title,
              subtitle,
              addressLine: item.display_name ?? `${title}, ${subtitle}`,
              landmark: a?.neighbourhood || a?.suburb || '',
              latitude: lat,
              longitude: lng,
            };
          })
          .filter((r): r is NonNullable<typeof r> => r !== null);

        return ok({ results });
      } catch {
        return ok({ results: [] });
      }
    }

    // Reverse geocode mode: GET /api/public/geocode?lat=...&lng=...
    const lat = Number(searchParams.get('lat'));
    const lng = Number(searchParams.get('lng'));

    if (
      !Number.isFinite(lat) ||
      !Number.isFinite(lng) ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180
    ) {
      return badRequest('Valid lat and lng (or q) query parameters are required.');
    }

    const result = await reverseGeocodeCoords(lat, lng);
    return ok(result);
  } catch (err) {
    return handleApiError(err);
  }
}
