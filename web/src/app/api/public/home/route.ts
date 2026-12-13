import { NextRequest } from 'next/server';
import { prisma } from '@/lib/prisma';
import { ok, handleApiError } from '@/lib/api-response';
import { EATSQUAD_PRIVACY_POLICY, EATSQUAD_TERMS } from '@/lib/legal';

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const cityIdParam = searchParams.get('cityId');
    const search = searchParams.get('search')?.trim();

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

    const branches = selectedCityId
      ? await prisma.branch.findMany({
          where: {
            cityId: selectedCityId,
            isServiceActive: true,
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
          },
        })
      : [];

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
