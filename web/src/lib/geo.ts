export interface Coordinates {
  latitude: number;
  longitude: number;
}

export interface OpeningHourSlot {
  open: string;
  close: string;
}

const WEEKDAYS = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'] as const;

export function isBranchCurrentlyOpen(params: {
  isOpen: boolean;
  isServiceActive?: boolean;
  overrideMode?: string | null;
  openingHours?: unknown;
  closedDays?: unknown;
  now?: Date;
}): boolean {
  if (params.isServiceActive === false) {
    return false;
  }

  const mode = (params.overrideMode ?? 'AUTO').toUpperCase();
  if (mode === 'FORCE_OPEN') {
    return true;
  }
  if (mode === 'FORCE_CLOSED') {
    return false;
  }

  if (!params.isOpen) {
    return false;
  }

  const now = params.now ?? new Date();
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Kolkata',
    weekday: 'short',
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  }).formatToParts(now);

  const weekdayShort = (
    parts.find((p) => p.type === 'weekday')?.value ?? ''
  )
    .toUpperCase()
    .slice(0, 3);
  const hourStr = parts.find((p) => p.type === 'hour')?.value ?? '00';
  const minStr = parts.find((p) => p.type === 'minute')?.value ?? '00';
  const currentHHMM = `${hourStr === '24' ? '00' : hourStr}:${minStr}`;

  if (Array.isArray(params.closedDays)) {
    const normalizedClosed = params.closedDays
      .filter((d): d is string => typeof d === 'string')
      .map((d) => d.trim().toUpperCase().slice(0, 3))
      .filter((d) => (WEEKDAYS as readonly string[]).includes(d));
    if (normalizedClosed.includes(weekdayShort)) {
      return false;
    }
  }

  if (Array.isArray(params.openingHours) && params.openingHours.length > 0) {
    const validSlots = params.openingHours.filter(
      (s): s is OpeningHourSlot =>
        Boolean(s) &&
        typeof s === 'object' &&
        typeof (s as OpeningHourSlot).open === 'string' &&
        typeof (s as OpeningHourSlot).close === 'string'
    );
    if (validSlots.length > 0) {
      return validSlots.some((slot) => {
        if (slot.close >= slot.open) {
          return currentHHMM >= slot.open && currentHHMM <= slot.close;
        }
        // Overnight slot (e.g. 20:00 -> 02:00)
        return currentHHMM >= slot.open || currentHHMM <= slot.close;
      });
    }
  }

  return true;
}

export function haversineDistanceKm(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number
): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

export function calculatePerKmDeliveryFee(
  distanceKm: number,
  perKmCharge: number
): number {
  if (!Number.isFinite(distanceKm) || distanceKm < 0) return perKmCharge;
  return Math.max(0, Math.round(distanceKm * perKmCharge));
}

export function isAllowedGoogleMapsUrl(rawUrl: string): boolean {
  try {
    const parsed = new URL(rawUrl);
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') return false;
    const host = parsed.hostname.toLowerCase();
    return (
      host === 'maps.app.goo.gl' ||
      host === 'goo.gl' ||
      host === 'maps.google.com' ||
      host === 'www.google.com' ||
      host === 'google.com' ||
      host.endsWith('.google.com') ||
      host.endsWith('.google.co.in')
    );
  } catch {
    return false;
  }
}

export function extractCoordsFromMapsUrl(
  rawUrl: string,
  options?: { fromHtml?: boolean }
): Coordinates | null {
  if (!rawUrl) return null;
  let decoded = rawUrl;
  if (!options?.fromHtml) {
    try {
      decoded = decodeURIComponent(rawUrl);
    } catch {
      decoded = rawUrl;
    }
  }

  const patterns: RegExp[] = options?.fromHtml
    ? [
        /!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)/,
        /@(-?\d+\.\d+),\s*(-?\d+\.\d+)/,
      ]
    : [
        /@(-?\d+\.\d+),\s*(-?\d+\.\d+)/,
        /!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)/,
        /[?&](?:q|ll|destination|center|sll)=(-?\d+\.\d+)(?:,|%2C)\s*(-?\d+\.\d+)/i,
        /\/search\/(-?\d+\.\d+)(?:,|%2C)\s*(-?\d+\.\d+)/i,
      ];

  for (const regex of patterns) {
    const match = decoded.match(regex);
    if (match) {
      const latitude = Number(match[1]);
      const longitude = Number(match[2]);
      if (
        Number.isFinite(latitude) &&
        Number.isFinite(longitude) &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180
      ) {
        return { latitude, longitude };
      }
    }
  }

  return null;
}

export function extractPlaceNameFromMapsUrl(rawUrl: string): string | null {
  try {
    const parsed = new URL(rawUrl);
    const match = parsed.pathname.match(/\/maps\/place\/([^/]+)/i);
    if (!match) return null;
    const raw = match[1].replace(/\+/g, ' ');
    let decoded = raw;
    try {
      decoded = decodeURIComponent(raw);
    } catch {
      decoded = raw;
    }
    const cleaned = decoded.trim();
    // Skip raw coordinate-only place segments
    if (!cleaned || /^-?\d+\.\d+,\s*-?\d+\.\d+$/.test(cleaned)) return null;
    return cleaned;
  } catch {
    return null;
  }
}

export async function forwardGeocodeAddress(query: string): Promise<Coordinates | null> {
  const parts = query
    .split(',')
    .map((p) => p.trim())
    .filter(Boolean);

  // Try full string first, then drop leading building/venue names so OSM can match area/locality
  const candidates: string[] = [];
  for (let i = 0; i < Math.min(parts.length, 4); i++) {
    const candidate = parts.slice(i).join(', ');
    if (candidate.length >= 4) candidates.push(candidate);
  }
  if (candidates.length === 0 && query.trim().length >= 4) {
    candidates.push(query.trim());
  }

  for (const q of candidates) {
    try {
      const res = await fetch(
        `https://nominatim.openstreetmap.org/search?format=jsonv2&limit=1&q=${encodeURIComponent(q)}`,
        {
          headers: {
            'User-Agent': 'EatSquadApp/1.0 (https://eatsquad.org)',
            'Accept-Language': 'en',
          },
          signal: AbortSignal.timeout(4000),
        }
      );
      if (!res.ok) continue;
      const results = (await res.json()) as { lat?: string; lon?: string }[];
      if (results.length > 0 && results[0].lat && results[0].lon) {
        const latitude = Number(results[0].lat);
        const longitude = Number(results[0].lon);
        if (
          Number.isFinite(latitude) &&
          Number.isFinite(longitude) &&
          latitude >= -90 &&
          latitude <= 90 &&
          longitude >= -180 &&
          longitude <= 180
        ) {
          return { latitude, longitude };
        }
      }
    } catch {
      // Try next fallback candidate
    }
  }

  return null;
}

export interface NominatimAddress {
  road?: string;
  neighbourhood?: string;
  suburb?: string;
  city?: string;
  town?: string;
  village?: string;
  state_district?: string;
  state?: string;
  postcode?: string;
}

export async function reverseGeocodeCoords(lat: number, lng: number) {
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
        signal: AbortSignal.timeout(3000),
      }
    );
    if (res.ok) {
      const data = (await res.json()) as {
        display_name?: string;
        address?: NominatimAddress;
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

  return { addressLine, landmark, mapsUrl, latitude: lat, longitude: lng };
}
