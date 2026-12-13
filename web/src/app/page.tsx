import { redirect } from 'next/navigation';
import { getAuthenticatedUser } from '@/lib/auth';

export default async function HomePage() {
  const user = await getAuthenticatedUser();
  if (!user) {
    redirect('/login');
  }
  if (user.role === 'MAIN_ADMIN') {
    redirect('/admin');
  }
  if (user.role === 'BRANCH_ADMIN') {
    redirect('/branch');
  }
  redirect('/login');
}
