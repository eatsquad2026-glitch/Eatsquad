import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { EATSQUAD_PRIVACY_POLICY, EATSQUAD_TERMS } from '@/lib/legal';
import {
  calculatePerKmDeliveryFee,
  haversineDistanceKm,
  isBranchCurrentlyOpen,
} from '@/lib/geo';

const CATEGORY_KEYWORDS: Record<string, string[]> = {
  biryani: ['biryani', 'briyani', 'biriyani', 'pulao'],
  grill: ['grill', 'tandoori', 'tikka', 'bbq', 'kebab', 'alfaham'],
  parotta: ['parota', 'parotta', 'dosa', 'dosai', 'roti', 'naan', 'chapathi', 'idly', 'idli'],
  gravy: ['gravy', 'masala', 'curry', 'kulambu', 'korma', 'butter chicken'],
  rice: ['fried rice', 'noodles', 'schezwan', 'chilli'],
  fry: ['fry', '65', 'roast', 'pepper', 'lollipop', 'wings'],
};

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const cityIdParam = searchParams.get('cityId');
    const search = searchParams.get('search')?.trim();
    const category = searchParams.get('category')?.trim().toLowerCase();
    const categoryKeywords = category ? CATEGORY_KEYWORDS[category] : undefined;
    const latParam = searchParams.get('lat');
    const lngParam = searchParams.get('lng');

    const userLat = latParam !== null ? Number(latParam) : null;
    const userLng = lngParam !== null ? Number(lngParam) : null;
    const hasCoords =
      userLat !== null &&
      userLng !== null &&
      Number.isFinite(userLat) &&
      Number.isFinite(userLng);

    const [cities, banners, settings] = await Promise.all([
      prisma.city.findMany({
        where: { isActive: true },
        orderBy: { name: 'asc' },
      }),
      prisma.banner.findMany({
        where: { isActive: true },
        orderBy: { sortOrder: 'asc' },
      }),
      prisma.platformSetting.findUnique({ where: { id: 'default' } }),
    ]);

    const selectedCityId = cityIdParam || cities[0]?.id;

    const rawBranches = await prisma.branch.findMany({
      where: {
        isServiceActive: true,
        ...(!hasCoords && selectedCityId ? { cityId: selectedCityId } : {}),
        ...(search
          ? {
              OR: [
                { name: { contains: search, mode: 'insensitive' } },
                { description: { contains: search, mode: 'insensitive' } },
                {
                  menuItems: {
                    some: {
                      isActive: true,
                      name: { contains: search, mode: 'insensitive' },
                    },
                  },
                },
              ],
            }
          : {}),
        ...(categoryKeywords && categoryKeywords.length > 0
          ? {
              menuItems: {
                some: {
                  isActive: true,
                  OR: categoryKeywords.map((k) => ({
                    name: { contains: k, mode: 'insensitive' as const },
                  })),
                },
              },
            }
          : {}),
      },
      orderBy: [{ isOpen: 'desc' }, { name: 'asc' }],
      select: {
        id: true,
        cityId: true,
        name: true,
        description: true,
        imageUrl: true,
        address: true,
        phone: true,
        isOpen: true,
        latitude: true,
        longitude: true,
        deliveryRadiusKm: true,
        perKmCharge: true,
        openingHours: true,
        closedDays: true,
        city: { select: { id: true, name: true, deliveryCharge: true } },
      },
    });

    const branches = rawBranches
      .map((branch) => {
        const liveIsOpen = isBranchCurrentlyOpen({
          isOpen: branch.isOpen,
          openingHours: branch.openingHours,
          closedDays: branch.closedDays,
        });

        if (
          hasCoords &&
          branch.latitude !== null &&
          branch.longitude !== null
        ) {
          const distanceKm = haversineDistanceKm(
            userLat,
            userLng,
            branch.latitude,
            branch.longitude
          );
          if (distanceKm > branch.deliveryRadiusKm) {
            return null;
          }
          const deliveryCharge = calculatePerKmDeliveryFee(
            distanceKm,
            branch.perKmCharge
          );
          return {
            ...branch,
            isOpen: liveIsOpen,
            distanceKm: Number(distanceKm.toFixed(2)),
            deliveryCharge,
          };
        }

        return {
          ...branch,
          isOpen: liveIsOpen,
          distanceKm: null,
          deliveryCharge:
            branch.perKmCharge || branch.city?.deliveryCharge || 15,
        };
      })
      .filter((b): b is NonNullable<typeof b> => b !== null);

    return ok({
      cities,
      selectedCityId: selectedCityId ?? null,
      banners,
      branches,
      settings,
      legal: {
        privacyPolicy: EATSQUAD_PRIVACY_POLICY,
        terms: EATSQUAD_TERMS,
      },
    });
  } catch (err) {
    return handleApiError(err);
  }
}
