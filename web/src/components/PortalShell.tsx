'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import {
  LayoutDashboard,
  ShoppingBag,
  Store,
  UtensilsCrossed,
  Users,
  BarChart3,
  Settings,
  LogOut,
  Bell,
  Menu,
  X,
  Tag,
} from 'lucide-react';
import { apiFetch, PortalUser } from '@/lib/client-api';

interface NavItem {
  label: string;
  href: string;
  icon: React.ReactNode;
}

interface NavGroup {
  heading: string;
  items: NavItem[];
}

const MAIN_ADMIN_GROUPS: NavGroup[] = [
  {
    heading: 'Overview',
    items: [
      { label: 'Dashboard', href: '/admin', icon: <LayoutDashboard className="h-4 w-4 shrink-0" /> },
      { label: 'Orders', href: '/admin/orders', icon: <ShoppingBag className="h-4 w-4 shrink-0" /> },
      { label: 'Reports', href: '/admin/reports', icon: <BarChart3 className="h-4 w-4 shrink-0" /> },
    ],
  },
  {
    heading: 'Management',
    items: [
      { label: 'Branches', href: '/admin/branches', icon: <Store className="h-4 w-4 shrink-0" /> },
      { label: 'Menu', href: '/admin/menu', icon: <UtensilsCrossed className="h-4 w-4 shrink-0" /> },
      { label: 'Offers', href: '/admin/offers', icon: <Tag className="h-4 w-4 shrink-0" /> },
      { label: 'Customers', href: '/admin/customers', icon: <Users className="h-4 w-4 shrink-0" /> },
      { label: 'Settings', href: '/admin/settings', icon: <Settings className="h-4 w-4 shrink-0" /> },
    ],
  },
];

const BRANCH_ADMIN_GROUPS: NavGroup[] = [
  {
    heading: 'Operations',
    items: [
      { label: 'Dashboard', href: '/branch', icon: <LayoutDashboard className="h-4 w-4 shrink-0" /> },
      { label: 'Orders', href: '/branch/orders', icon: <ShoppingBag className="h-4 w-4 shrink-0" /> },
      { label: 'Menu', href: '/branch/menu', icon: <UtensilsCrossed className="h-4 w-4 shrink-0" /> },
      { label: 'Reports', href: '/branch/reports', icon: <BarChart3 className="h-4 w-4 shrink-0" /> },
    ],
  },
];

export function PortalShell({
  role,
  children,
}: {
  role: 'MAIN_ADMIN' | 'BRANCH_ADMIN';
  children: React.ReactNode;
}) {
  const pathname = usePathname();
  const router = useRouter();
  const [user, setUser] = useState<PortalUser | null>(null);
  const [loading, setLoading] = useState(true);
  const [newOrderCount, setNewOrderCount] = useState(0);
  const [mobileOpen, setMobileOpen] = useState(false);

  useEffect(() => {
    let active = true;
    apiFetch<{ user: PortalUser }>('/api/auth/me')
      .then((res) => {
        if (!active) return;
        if (res.user.role !== role) {
          router.replace(
            res.user.role === 'MAIN_ADMIN'
              ? '/admin'
              : res.user.role === 'BRANCH_ADMIN'
              ? '/branch'
              : '/login'
          );
          return;
        }
        setUser(res.user);
        setLoading(false);
      })
      .catch(() => {
        if (active) router.replace('/login');
      });

    return () => {
      active = false;
    };
  }, [role, router]);

  useEffect(() => {
    if (mobileOpen) {
      document.body.style.overflow = 'hidden';
    } else {
      document.body.style.overflow = '';
    }
    return () => {
      document.body.style.overflow = '';
    };
  }, [mobileOpen]);

  useEffect(() => {
    if (!user) return;
    const endpoint =
      role === 'MAIN_ADMIN'
        ? '/api/admin/orders?status=PLACED'
        : '/api/branch/orders?status=PLACED';

    const checkIncoming = async () => {
      try {
        const data = await apiFetch<{ orders: { id: string }[] }>(endpoint);
        setNewOrderCount(data.orders.length);
      } catch {
        // Ignore transient polling errors
      }
    };

    checkIncoming();
    const timer = setInterval(checkIncoming, 12000);
    return () => clearInterval(timer);
  }, [user, role]);

  const handleLogout = async () => {
    await apiFetch('/api/auth/logout', { method: 'POST' });
    router.replace('/login');
  };

  if (loading || !user) {
    return (
      <div className="flex min-h-dvh flex-col items-center justify-center bg-[#0F1115] px-4">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          src="/brand/logo-horizontal.png?v=2"
          alt="Eatsquad Delivery"
          className="h-auto w-40 object-contain"
        />
        <div className="mt-4 text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-400">
          Loading Portal...
        </div>
      </div>
    );
  }

  const navGroups = role === 'MAIN_ADMIN' ? MAIN_ADMIN_GROUPS : BRANCH_ADMIN_GROUPS;
  const allNavItems = navGroups.flatMap((g) => g.items);
  const ordersHref = role === 'MAIN_ADMIN' ? '/admin/orders' : '/branch/orders';
  const activeNavLabel =
    allNavItems.find((item) => item.href === pathname)?.label ?? 'Overview';
  const userInitial = (user.name?.trim()[0] || 'E').toUpperCase();

  return (
    <div className="flex min-h-dvh bg-slate-50 text-slate-900">
      {/* Mobile Drawer Backdrop */}
      {mobileOpen && (
        <div
          onClick={() => setMobileOpen(false)}
          aria-hidden="true"
          className="fixed inset-0 z-40 bg-slate-950/60 backdrop-blur-xs transition-opacity lg:hidden"
        />
      )}

      {/* Sidebar — Unified 20px Left Axis & 64px (h-16) Top Horizon */}
      <aside
        className={`fixed inset-y-0 left-0 z-50 flex w-60 shrink-0 flex-col border-r border-slate-800/80 bg-[#0F1115] text-slate-200 transition-transform duration-200 ease-out lg:sticky lg:top-0 lg:z-30 lg:h-dvh lg:translate-x-0 ${
          mobileOpen ? 'translate-x-0' : '-translate-x-full'
        }`}
      >
        {/* Top Brand Bar — Exact h-16 matching main top header, px-5 (20px) left rail */}
        <div className="flex h-16 shrink-0 items-center justify-between border-b border-white/[0.08] px-5">
          <Link href={role === 'MAIN_ADMIN' ? '/admin' : '/branch'} className="flex items-center">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src="/brand/logo-horizontal.png?v=2"
              alt="Eatsquad Delivery"
              className="block h-10 w-auto object-contain select-none"
            />
          </Link>
          <button
            type="button"
            onClick={() => setMobileOpen(false)}
            aria-label="Close navigation menu"
            className="rounded-lg p-1.5 text-slate-400 hover:bg-white/10 hover:text-white lg:hidden"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        {/* Navigation Groups — Outer px-2.5 (10px) + Inner px-2.5 (10px) = 20px Left Rail */}
        <nav className="flex-1 space-y-6 overflow-y-auto px-2.5 py-5">
          {navGroups.map((group) => (
            <div key={group.heading}>
              <div className="mb-2 px-2.5 text-[10px] font-bold uppercase tracking-[0.14em] text-slate-500">
                {group.heading}
              </div>
              <div className="space-y-0.5">
                {group.items.map((item) => {
                  const isActive = pathname === item.href;
                  return (
                    <Link
                      key={item.href}
                      href={item.href}
                      onClick={() => setMobileOpen(false)}
                      className={`group relative flex items-center justify-between rounded-lg px-2.5 py-2 text-[13.5px] transition-colors ${
                        isActive
                          ? 'bg-amber-400/12 font-semibold text-amber-400 ring-1 ring-inset ring-amber-400/20'
                          : 'font-medium text-slate-400 hover:bg-white/[0.05] hover:text-slate-100'
                      }`}
                    >
                      <span className="flex items-center gap-2.5">
                        <span
                          className={
                            isActive
                              ? 'text-amber-400'
                              : 'text-slate-400 transition-colors group-hover:text-slate-200'
                          }
                        >
                          {item.icon}
                        </span>
                        <span>{item.label}</span>
                      </span>

                      {item.label === 'Orders' && newOrderCount > 0 && (
                        <span className="rounded-full bg-amber-400 px-2 py-0.5 text-[11px] font-bold leading-none text-slate-950">
                          {newOrderCount}
                        </span>
                      )}
                    </Link>
                  );
                })}
              </div>
            </div>
          ))}
        </nav>

        {/* Compact Single-Row Profile Footer — px-5 (20px) Left Rail */}
        <div className="shrink-0 border-t border-white/[0.08] px-5 py-3.5">
          <div className="flex items-center justify-between gap-2.5">
            <div className="flex min-w-0 items-center gap-2.5">
              <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-amber-400/15 text-xs font-bold text-amber-400 ring-1 ring-inset ring-amber-400/25">
                {userInitial}
              </div>
              <div className="min-w-0">
                <div className="truncate text-xs font-semibold leading-tight text-slate-100">
                  {user.name}
                </div>
                <div className="mt-0.5 truncate text-[11px] leading-tight text-slate-500">
                  {user.email}
                </div>
              </div>
            </div>

            <button
              type="button"
              onClick={handleLogout}
              title="Sign Out"
              aria-label="Sign Out"
              className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-white/10 bg-white/[0.03] text-slate-400 transition hover:border-rose-500/30 hover:bg-rose-500/10 hover:text-rose-400"
            >
              <LogOut className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="flex min-w-0 flex-1 flex-col">
        {/* Top Bar — Exact h-16 matching sidebar brand bar */}
        <header className="sticky top-0 z-30 flex h-16 shrink-0 items-center justify-between gap-3 border-b border-slate-200 bg-white/95 px-4 backdrop-blur-xs sm:px-6 lg:px-8">
          <div className="flex min-w-0 items-center gap-3">
            <button
              type="button"
              onClick={() => setMobileOpen(true)}
              aria-label="Open navigation menu"
              className="rounded-lg border border-slate-200 p-2 text-slate-600 hover:bg-slate-50 lg:hidden"
            >
              <Menu className="h-5 w-5" />
            </button>
            <div className="flex min-w-0 items-center gap-2 text-sm">
              <span className="hidden font-medium text-slate-400 sm:inline">
                {role === 'MAIN_ADMIN'
                  ? 'Platform Operations'
                  : `${user.branch?.name ?? 'Branch'} Portal`}
              </span>
              <span className="hidden text-slate-300 sm:inline">/</span>
              <span className="truncate font-semibold text-slate-800">{activeNavLabel}</span>
            </div>
          </div>

          <div className="flex shrink-0 items-center gap-2.5">
            {newOrderCount > 0 && (
              <Link
                href={ordersHref}
                className="inline-flex items-center gap-1.5 rounded-full border border-amber-300 bg-amber-100 px-3 py-1.5 text-xs font-semibold text-amber-900 animate-pulse"
              >
                <Bell className="h-3.5 w-3.5 shrink-0 text-amber-700" />
                <span>{newOrderCount} New</span>
                <span className="hidden sm:inline">
                  {newOrderCount === 1 ? 'Order' : 'Orders'} Pending
                </span>
              </Link>
            )}
          </div>
        </header>

        <main className="mx-auto w-full max-w-7xl flex-1 p-4 sm:p-6 lg:p-8">{children}</main>
      </div>
    </div>
  );
}
