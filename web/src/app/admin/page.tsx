'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import {
  ArrowRight,
  IndianRupee,
  Settings,
  ShoppingBag,
  Store,
  Tag,
  Users,
  UtensilsCrossed,
} from 'lucide-react';
import { apiFetch } from '@/lib/client-api';

interface DashboardData {
  stats: {
    orders: number;
    branches: number;
    customers: number;
    totalSales: number;
  };
}

const QUICK_LINKS = [
  {
    title: 'Orders',
    description: 'Accept, prepare, update status, and share orders on WhatsApp.',
    href: '/admin/orders',
    icon: ShoppingBag,
    iconBg: 'bg-sky-50 text-sky-600 border-sky-100',
  },
  {
    title: 'Branches',
    description: 'Manage restaurant hours, Following Hours / Open Now / Closed Now, and delivery fees.',
    href: '/admin/branches',
    icon: Store,
    iconBg: 'bg-amber-50 text-amber-600 border-amber-100',
  },
  {
    title: 'Menu',
    description: 'Add dishes, update prices, upload photos, and toggle stock availability.',
    href: '/admin/menu',
    icon: UtensilsCrossed,
    iconBg: 'bg-orange-50 text-orange-600 border-orange-100',
  },
  {
    title: 'Offers',
    description: 'Add, hide, reorder, or remove promotional banners on the mobile Home screen.',
    href: '/admin/offers',
    icon: Tag,
    iconBg: 'bg-pink-50 text-pink-600 border-pink-100',
  },
  {
    title: 'Customers',
    description: 'View registered customers, contact details, and account status.',
    href: '/admin/customers',
    icon: Users,
    iconBg: 'bg-violet-50 text-violet-600 border-violet-100',
  },
  {
    title: 'Settings',
    description: 'Pause app temporarily, minimum order amount, and support contact info.',
    href: '/admin/settings',
    icon: Settings,
    iconBg: 'bg-slate-100 text-slate-700 border-slate-200',
  },
];

export default function MainAdminDashboard() {
  const [data, setData] = useState<DashboardData | null>(null);

  useEffect(() => {
    apiFetch<DashboardData>('/api/admin/dashboard').then(setData).catch(console.error);
  }, []);

  const kpis = [
    {
      label: 'Total Orders',
      value: data ? data.stats.orders.toLocaleString('en-IN') : null,
      subtext: 'All-time platform orders',
      icon: ShoppingBag,
      iconClass: 'bg-sky-50 text-sky-600 border-sky-100',
      valueClass: 'text-slate-900',
      skeletonWidth: 'w-16',
    },
    {
      label: 'Active Branches',
      value: data ? data.stats.branches.toLocaleString('en-IN') : null,
      subtext: 'Live restaurant partners',
      icon: Store,
      iconClass: 'bg-amber-50 text-amber-600 border-amber-100',
      valueClass: 'text-slate-900',
      skeletonWidth: 'w-14',
    },
    {
      label: 'Customers',
      value: data ? data.stats.customers.toLocaleString('en-IN') : null,
      subtext: 'Registered app accounts',
      icon: Users,
      iconClass: 'bg-violet-50 text-violet-600 border-violet-100',
      valueClass: 'text-slate-900',
      skeletonWidth: 'w-14',
    },
    {
      label: 'Delivered Sales',
      value: data ? `₹${data.stats.totalSales.toLocaleString('en-IN')}` : null,
      subtext: 'Total completed revenue',
      icon: IndianRupee,
      iconClass: 'bg-emerald-50 text-emerald-600 border-emerald-100',
      valueClass: 'text-emerald-700',
      skeletonWidth: 'w-28',
    },
  ];

  return (
    <div className="space-y-8">
      {/* Header */}
      <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 sm:text-[26px]">
            Business Dashboard
          </h1>
          <p className="mt-1 text-sm text-slate-500">
            Platform-wide overview across all restaurant branches.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2.5">
          <Link
            href="/admin/branches"
            className="inline-flex items-center gap-1.5 rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-xs font-bold text-slate-700 shadow-2xs transition hover:bg-slate-50"
          >
            <Store className="h-3.5 w-3.5" />
            Manage Branches
          </Link>
          <Link
            href="/admin/orders"
            className="inline-flex items-center gap-1.5 rounded-xl bg-amber-400 px-4 py-2.5 text-xs font-bold text-slate-950 shadow-2xs transition hover:bg-amber-500"
          >
            View Orders
            <ArrowRight className="h-3.5 w-3.5" />
          </Link>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {kpis.map((kpi) => {
          const Icon = kpi.icon;
          return (
            <div
              key={kpi.label}
              className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs transition hover:border-slate-300 hover:shadow-sm"
            >
              <div className="flex items-start justify-between gap-3">
                <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
                  {kpi.label}
                </div>
                <div
                  className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl border ${kpi.iconClass}`}
                >
                  <Icon className="h-4 w-4" />
                </div>
              </div>
              {kpi.value !== null ? (
                <div
                  className={`mt-3 truncate text-3xl font-extrabold tracking-tight ${kpi.valueClass}`}
                >
                  {kpi.value}
                </div>
              ) : (
                <div
                  className={`mt-4 h-8 animate-pulse rounded-md bg-slate-200 ${kpi.skeletonWidth}`}
                />
              )}
              <div className="mt-1.5 text-xs text-slate-400">{kpi.subtext}</div>
            </div>
          );
        })}
      </div>

      {/* Quick Actions */}
      <div className="space-y-3.5">
        <div>
          <h2 className="text-base font-bold text-slate-900">Quick Management</h2>
          <p className="text-xs text-slate-500">
            Jump straight to any section to manage your platform.
          </p>
        </div>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {QUICK_LINKS.map((item) => {
            const Icon = item.icon;
            return (
              <Link
                key={item.href}
                href={item.href}
                className="group flex flex-col justify-between rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs transition hover:border-amber-300 hover:shadow-sm"
              >
                <div className="flex items-start gap-3.5">
                  <div
                    className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border ${item.iconBg}`}
                  >
                    <Icon className="h-5 w-5" />
                  </div>
                  <div className="min-w-0">
                    <div className="flex items-center justify-between gap-2">
                      <h3 className="text-sm font-bold text-slate-900 group-hover:text-amber-700">
                        {item.title}
                      </h3>
                      <ArrowRight className="h-4 w-4 text-slate-300 transition group-hover:translate-x-0.5 group-hover:text-amber-600" />
                    </div>
                    <p className="mt-1 text-xs leading-relaxed text-slate-500">
                      {item.description}
                    </p>
                  </div>
                </div>
              </Link>
            );
          })}
        </div>
      </div>
    </div>
  );
}
