import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { EATSQUAD_PRIVACY_POLICY, EATSQUAD_TERMS } from '@/lib/legal';
import {
  calculatePerKmDeliveryFee,
  haversineDistanceKm,
  isBranchCurrentlyOpen,
} from '@/lib/geo';

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const cityIdParam = searchParams.get('cityId');
    const search = searchParams.get('search')?.trim().toLowerCase();
    const latParam = searchParams.get('lat');
    const lngParam = searchParams.get('lng');

    const userLat = latParam !== null ? Number(latParam) : null;
    const userLng = lngParam !== null ? Number(lngParam) : null;
    const hasCoords =
      userLat !== null &&
      userLng !== null &&
      Number.isFinite(userLat) &&
      Number.isFinite(userLng);

    // Fetch cities, active offer banners, settings, and active branches in ONE parallel round-trip
    const [cities, banners, settings, rawBranches] = await Promise.all([
      prisma.city.findMany({
        where: { isActive: true },
        orderBy: { name: 'asc' },
      }),
      prisma.banner.findMany({
        where: { isActive: true },
        orderBy: [{ sortOrder: 'asc' }, { createdAt: 'desc' }],
        select: {
          id: true,
          title: true,
          imageUrl: true,
          targetBranchId: true,
        },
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
          overrideMode: true,
          isDelayed: true,
          isStarRated: true,
          isPureVeg: true,
          isSeafood: true,
          isSweets: true,
          latitude: true,
          longitude: true,
          deliveryRadiusKm: true,
          perKmCharge: true,
          openingHours: true,
          closedDays: true,
          city: { select: { id: true, name: true, deliveryCharge: true } },
          menuItems: {
            where: { isActive: true },
            select: { name: true, imageUrl: true },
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

        if (search) {
          const matchesBranch =
            branch.name.toLowerCase().includes(search) ||
            (branch.description?.toLowerCase().includes(search) ?? false);
          const matchesItem = branch.menuItems.some((m) =>
            m.name.toLowerCase().includes(search)
          );
          if (!matchesBranch && !matchesItem) {
            return null;
          }
        }

        const featuredDish = branch.menuItems.find(
          (m) =>
            m.imageUrl &&
            m.imageUrl.trim().length > 0 &&
            !m.imageUrl.includes('default_image.png')
        );

        const liveIsOpen = isBranchCurrentlyOpen({
          isOpen: branch.isOpen,
          overrideMode: branch.overrideMode,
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
            featuredImageUrl: featuredDish?.imageUrl ?? null,
          };
        }

        return {
          ...branchPublic,
          isOpen: liveIsOpen,
          distanceKm: null,
          deliveryCharge:
            branch.perKmCharge || branch.city?.deliveryCharge || 20,
          featuredImageUrl: featuredDish?.imageUrl ?? null,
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
