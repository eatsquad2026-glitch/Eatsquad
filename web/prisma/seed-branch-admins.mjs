import { PrismaClient, UserRole } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

const STORE_LOGINS = [
  {
    branchName: 'ALAGAPPA',
    name: 'ALAGAPPA Admin',
    email: 'alagappa.eatsquad@gmail.com',
    password: 'Alagappa@2026',
  },
  {
    branchName: 'CHETTIYAR',
    name: 'CHETTIYAR Admin',
    email: 'chettiyar.eatsquad@gmail.com',
    password: 'Chettiyar@2026',
  },
  {
    branchName: 'JOSH',
    name: 'JOSH Admin',
    email: 'josh.eatsquad@gmail.com',
    password: 'Josh@2026',
  },
  {
    branchName: 'MALLIGAI Restaurant',
    name: 'MALLIGAI Restaurant Admin',
    email: 'malligai.eatsquad@gmail.com',
    password: 'Malligai@2026',
  },
  {
    branchName: 'MANIAM',
    name: 'MANIAM Admin',
    email: 'maniam.eatsquad@gmail.com',
    password: 'Maniam@2026',
  },
  {
    branchName: 'NEW MOHAN',
    name: 'NEW MOHAN Admin',
    email: 'newmohan.eatsquad@gmail.com',
    password: 'NewMohan@2026',
  },
  {
    branchName: 'New SENTHIL HOTEL',
    name: 'New SENTHIL HOTEL Admin',
    email: 'newsenthil.eatsquad@gmail.com',
    password: 'NewSenthil@2026',
  },
  {
    branchName: 'Sri surya',
    name: 'Sri surya Admin',
    email: 'srisurya.eatsquad@gmail.com',
    password: 'SriSurya@2026',
  },
  {
    branchName: 'UDUMALAI Mess',
    name: 'UDUMALAI Mess Admin',
    email: 'udumalai.eatsquad@gmail.com',
    password: 'Udumalai@2026',
  },
  {
    branchName: 'VENU',
    name: 'VENU Admin',
    email: 'venu.eatsquad@gmail.com',
    password: 'Venu@2026',
  },
];

async function main() {
  const branches = await prisma.branch.findMany({
    select: { id: true, name: true },
  });
  const byName = new Map(branches.map((b) => [b.name, b]));

  for (const entry of STORE_LOGINS) {
    const branch = byName.get(entry.branchName);
    if (!branch) {
      console.warn(`SKIP (branch not found): ${entry.branchName}`);
      continue;
    }

    const passwordHash = await bcrypt.hash(entry.password, 10);
    await prisma.user.upsert({
      where: { email: entry.email },
      update: {
        name: entry.name,
        passwordHash,
        role: UserRole.BRANCH_ADMIN,
        branchId: branch.id,
        isActive: true,
        emailVerified: true,
        emailVerifiedAt: new Date(),
        deletedAt: null,
      },
      create: {
        name: entry.name,
        email: entry.email,
        passwordHash,
        role: UserRole.BRANCH_ADMIN,
        branchId: branch.id,
        isActive: true,
        emailVerified: true,
        emailVerifiedAt: new Date(),
      },
    });

    console.log(`READY: ${entry.branchName} -> ${entry.email}`);
  }
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
