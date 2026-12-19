import { NextRequest } from 'next/server';
import { ok, badRequest, handleApiError } from '@/lib/api-response';

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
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
      return badRequest('Valid lat and lng query parameters are required.');
    }

    const mapsUrl = `https://maps.google.com/?q=${lat.toFixed(6)},${lng.toFixed(6)}`;
    let addressLine = `${lat.toFixed(5)}, ${lng.toFixed(5)}`;
    let landmark = '';

    try {
      const res = await fetch(
        `https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${lat}&lon=${lng}`,
        {
          headers: {
            'User-Agent': 'EatSquadApp/1.0 (https://eatsquad.org)',
            'Accept-Language': 'en',
          },
          signal: AbortSignal.timeout(2500),
        }
      );
      if (res.ok) {
        const data = (await res.json()) as {
          display_name?: string;
          address?: {
            road?: string;
            neighbourhood?: string;
            suburb?: string;
            city?: string;
            town?: string;
            village?: string;
            state_district?: string;
            postcode?: string;
          };
        };
        const a = data.address;
        if (a) {
          const parts = [
            a.road,
            a.neighbourhood || a.suburb,
            a.city || a.town || a.village || a.state_district,
            a.postcode,
          ].filter(Boolean);
          if (parts.length > 0) {
            addressLine = parts.join(', ');
          } else if (data.display_name) {
            addressLine = data.display_name;
          }
          landmark = a.neighbourhood || a.suburb || '';
        } else if (data.display_name) {
          addressLine = data.display_name;
        }
      }
    } catch {
      // Fall back to coordinate string if reverse geocoder is unreachable
    }

    return ok({ addressLine, landmark, mapsUrl, latitude: lat, longitude: lng });
  } catch (err) {
    return handleApiError(err);
  }
}
