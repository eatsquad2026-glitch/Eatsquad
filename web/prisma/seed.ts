import { PrismaClient, UserRole } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  // 1. Default Platform Settings (empty until configured by Main Admin)
  await prisma.platformSetting.upsert({
    where: { id: 'default' },
    update: {
      minimumOrderAmount: 0,
      defaultDeliveryCharge: 0,
      supportPhone: '',
      supportWhatsapp: '',
      supportEmail: '',
      aboutText: '',
    },
    create: {
      id: 'default',
      minimumOrderAmount: 0,
      defaultDeliveryCharge: 0,
      supportPhone: '',
      supportWhatsapp: '',
      supportEmail: '',
      aboutText: '',
    },
  });

  // 2. Initial City: Tiruppur
  await prisma.city.upsert({
    where: { name: 'Tiruppur' },
    update: {},
    create: {
      name: 'Tiruppur',
      deliveryCharge: 40,
      isActive: true,
    },
  });

  // 3. Remove any previous demo logins if present
  await prisma.user.deleteMany({
    where: {
      email: { in: ['admin@eatsquad.in', 'spicekitchen@eatsquad.in'] },
    },
  });

  // 4. Main Admin Account
  const adminPasswordHash = await bcrypt.hash('eatsquadviki@2026', 10);
  await prisma.user.upsert({
    where: { email: 'eatsquad2026@gmail.com' },
    update: {
      passwordHash: adminPasswordHash,
      role: UserRole.MAIN_ADMIN,
      isActive: true,
      emailVerified: true,
      deletedAt: null,
    },
    create: {
      name: 'Eatsquad Main Admin',
      email: 'eatsquad2026@gmail.com',
      passwordHash: adminPasswordHash,
      role: UserRole.MAIN_ADMIN,
      emailVerified: true,
      emailVerifiedAt: new Date(),
      isActive: true,
    },
  });

  console.log('Seed completed: Tiruppur, PlatformSetting, and Main Admin (eatsquad2026@gmail.com).');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
