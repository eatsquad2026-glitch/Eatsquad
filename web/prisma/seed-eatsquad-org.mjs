import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();
const STORE_ID = '8401991';

function parseOpeningHours(label) {
  const s = (label || '').toLowerCase();
  if (s.includes('surya')) {
    return [
      { open: '11:30', close: '16:00' },
      { open: '18:40', close: '22:30' },
    ];
  }
  if (s.includes('alagappa')) {
    return [
      { open: '12:00', close: '16:00' },
      { open: '18:45', close: '22:00' },
    ];
  }
  if (s.includes('ck ') || s.includes('chettiyar')) {
    return [{ open: '12:00', close: '22:15' }];
  }
  if (s.includes('mohan') || s.includes('maniam')) {
    return [
      { open: '11:30', close: '16:00' },
      { open: '18:40', close: '22:20' },
    ];
  }
  if (s.includes('vb') || s.includes('venu')) {
    return [
      { open: '12:15', close: '15:30' },
      { open: '18:45', close: '21:40' },
    ];
  }
  if (s.includes('josh') || s.includes('evening')) {
    return [{ open: '18:00', close: '22:30' }];
  }
  if (s.includes('udumalai') || s.includes('afternoon')) {
    return [{ open: '12:00', close: '16:00' }];
  }
  return [
    { open: '11:00', close: '16:00' },
    { open: '18:00', close: '22:30' },
  ];
}

function guessIsVeg(name, item) {
  if (typeof item.food_type === 'number') {
    // DotPe food_type: 1 = Veg, 2 = Non-Veg, 3 = Egg
    if (item.food_type === 1) return true;
    if (item.food_type === 2 || item.food_type === 3) return false;
  }
  const n = (name || '').toLowerCase();
  const nonVegWords = [
    'chicken',
    'ckn',
    'mutton',
    'muton',
    'kozhi',
    'fish',
    'prawn',
    'egg',
    'biryani',
    'briyani',
    'non veg',
    'leg piece',
    'lolypop',
    'lollipop',
    'crab',
    'kaadai',
    'quail',
    'beef',
    'lamb',
  ];
  if (n.includes('veg ') || n.includes('paneer') || n.includes('mushroom') || n.includes('gobi') || n.includes('plain briyani') || n.includes('plain biryani')) {
    return true;
  }
  return !nonVegWords.some((w) => n.includes(w));
}

async function fetchCategoryItems(categoryId) {
  const all = [];
  let page = 0;
  while (true) {
    const url = `https://api.dotshowroom.in/api/dotk/catalog/getItemsBasicDetails/${STORE_ID}?category_id=${categoryId}&category_type=0&page_no=${page}&items_per_page=100`;
    const res = await fetch(url);
    if (!res.ok) break;
    const data = await res.json();
    const items = Array.isArray(data.items) ? data.items : [];
    all.push(...items);
    if (!data.next_page || items.length === 0) break;
    page += 1;
  }
  return all;
}

async function main() {
  console.log('Fetching https://www.eatsquad.org catalog...');
  const html = await fetch('https://www.eatsquad.org').then((r) => r.text());
  const match = html.match(/<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/);
  if (!match) {
    throw new Error('Could not find __NEXT_DATA__ on eatsquad.org');
  }

  const nextData = JSON.parse(match[1]);
  const collections = nextData.props?.pageProps?.ssrStore?.catalogReducer?.collections || [];
  console.log(`Found ${collections.length} restaurants on eatsquad.org`);

  let city = await prisma.city.findFirst({
    where: { name: { equals: 'Tiruppur', mode: 'insensitive' } },
  });
  if (!city) {
    city = await prisma.city.create({
      data: { name: 'Tiruppur', deliveryCharge: 15, isActive: true },
    });
  }

  let totalBranchesCreated = 0;
  let totalItemsCreated = 0;

  for (const col of collections) {
    const branchName = (col.name || '').trim();
    if (!branchName) continue;

    const firstCatName = col.categories?.[0]?.name || branchName;
    const openingHours = parseOpeningHours(`${branchName} ${firstCatName}`);

    let branch = await prisma.branch.findFirst({
      where: {
        cityId: city.id,
        name: { equals: branchName, mode: 'insensitive' },
      },
    });

    if (!branch) {
      branch = await prisma.branch.create({
        data: {
          cityId: city.id,
          name: branchName,
          description: firstCatName.replace(/✴️|🟠/g, '').trim().slice(0, 200),
          imageUrl: col.image_url || null,
          address: 'Tiruppur, Tamil Nadu',
          phone: '9876543210',
          latitude: 11.1085,
          longitude: 77.3411,
          deliveryRadiusKm: 15,
          perKmCharge: 15,
          openingHours,
          isServiceActive: true,
          isOpen: true,
        },
      });
      totalBranchesCreated += 1;
    } else {
      await prisma.branch.update({
        where: { id: branch.id },
        data: {
          imageUrl: branch.imageUrl || col.image_url || null,
          openingHours: branch.openingHours ?? openingHours,
          latitude: branch.latitude ?? 11.1085,
          longitude: branch.longitude ?? 77.3411,
        },
      });
    }

    const existingItems = await prisma.menuItem.findMany({
      where: { branchId: branch.id },
      select: { name: true },
    });
    const existingNames = new Set(existingItems.map((i) => i.name.toLowerCase()));

    const cats = Array.isArray(col.categories) ? col.categories : [];
    const seenInRun = new Set();
    const toCreate = [];

    for (const cat of cats) {
      const items = await fetchCategoryItems(cat.id);
      for (const item of items) {
        const name = (item.name || '').trim();
        if (!name || name.length < 2) continue;
        const key = name.toLowerCase();
        if (existingNames.has(key) || seenInRun.has(key)) continue;
        seenInRun.add(key);

        const price = Math.max(1, Math.round(Number(item.price || item.mrp || 0)));
        const imageUrl = item.image_url || item.thumbnail_url || null;
        const description = (item.description || item.short_description || '').trim() || null;

        toCreate.push({
          branchId: branch.id,
          categoryId: null,
          name: name.slice(0, 120),
          description: description ? description.slice(0, 400) : null,
          imageUrl,
          price,
          isVeg: guessIsVeg(name, item),
          isAvailable: item.in_stock !== false,
          isActive: true,
        });
      }
    }

    if (toCreate.length > 0) {
      await prisma.menuItem.createMany({ data: toCreate });
      totalItemsCreated += toCreate.length;
    }
    console.log(`- ${branchName}: +${toCreate.length} items`);
  }

  console.log(`\nDone! Created ${totalBranchesCreated} branches and ${totalItemsCreated} menu items.`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
