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
    const search = searchParams.get('search')?.trim().toLowerCase();
    const category = searchParams.get('category')?.trim().toLowerCase();
    const latParam = searchParams.get('lat');
    const lngParam = searchParams.get('lng');

    const userLat = latParam !== null ? Number(latParam) : null;
    const userLng = lngParam !== null ? Number(lngParam) : null;
    const hasCoords =
      userLat !== null &&
      userLng !== null &&
      Number.isFinite(userLat) &&
      Number.isFinite(userLng);

    // Fetch cities, settings, and active branches in ONE parallel round-trip
    const [cities, settings, rawBranches] = await Promise.all([
      prisma.city.findMany({
        where: { isActive: true },
        orderBy: { name: 'asc' },
      }),
      prisma.platformSetting.findUnique({ where: { id: 'default' } }),
      prisma.branch.findMany({
        where: { isServiceActive: true },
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
          menuItems: {
            where: { isActive: true },
            select: { name: true },
          },
        },
      }),
    ]);

    const selectedCityId = cityIdParam || cities[0]?.id;

    const branches = rawBranches
      .map((branch) => {
        if (!hasCoords && selectedCityId && branch.cityId !== selectedCityId) {
          return null;
        }

        const itemNamesLower = branch.menuItems.map((m) => m.name.toLowerCase());

        if (search) {
          const matchesBranch =
            branch.name.toLowerCase().includes(search) ||
            (branch.description?.toLowerCase().includes(search) ?? false);
          const matchesItem = itemNamesLower.some((n) => n.includes(search));
          if (!matchesBranch && !matchesItem) {
            return null;
          }
        }

        const matchedCategories: string[] = [];
        for (const [catId, keys] of Object.entries(CATEGORY_KEYWORDS)) {
          if (itemNamesLower.some((n) => keys.some((k) => n.includes(k)))) {
            matchedCategories.push(catId);
          }
        }

        if (
          category &&
          CATEGORY_KEYWORDS[category] &&
          !matchedCategories.includes(category)
        ) {
          return null;
        }

        const liveIsOpen = isBranchCurrentlyOpen({
          isOpen: branch.isOpen,
          openingHours: branch.openingHours,
          closedDays: branch.closedDays,
        });

        const { menuItems: _unusedMenuItems, ...branchPublic } = branch;
        void _unusedMenuItems;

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
            ...branchPublic,
            isOpen: liveIsOpen,
            distanceKm: Number(distanceKm.toFixed(2)),
            deliveryCharge,
            matchedCategories,
          };
        }

        return {
          ...branchPublic,
          isOpen: liveIsOpen,
          distanceKm: null,
          deliveryCharge:
            branch.perKmCharge || branch.city?.deliveryCharge || 15,
          matchedCategories,
        };
      })
      .filter((b): b is NonNullable<typeof b> => b !== null);

    return ok({
      cities,
      selectedCityId: selectedCityId ?? null,
      banners: [],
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
