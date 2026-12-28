'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { Clock, Loader2 } from 'lucide-react';
import { StatusBadge } from '@/components/StatusBadge';
import { KpiCardSkeleton } from '@/components/Skeleton';
import { apiFetch } from '@/lib/client-api';

interface BranchDashboardData {
  branch: {
    id: string;
    name: string;
    isOpen: boolean;
    overrideMode?: 'AUTO' | 'FORCE_OPEN' | 'FORCE_CLOSED';
    isDelayed?: boolean;
    isServiceActive: boolean;
    city: { name: string };
  };
  stats: {
    totalOrders: number;
    todayOrders: number;
    newOrders: number;
    pendingOrders: number;
    completedOrders: number;
    cancelledOrders: number;
    dailySales: number;
    monthlySales: number;
  };
  recentOrders: {
    id: string;
    orderCode: string;
    status: string;
    totalAmount: number;
    customer: { name: string };
  }[];
}

export default function BranchDashboardPage() {
  const [data, setData] = useState<BranchDashboardData | null>(null);
  const [busyMode, setBusyMode] = useState<string | null>(null);

  const loadDashboard = async () => {
    const res = await apiFetch<BranchDashboardData>('/api/branch/dashboard');
    setData(res);
  };

  useEffect(() => {
    let active = true;
    apiFetch<BranchDashboardData>('/api/branch/dashboard')
      .then((res) => {
        if (active) setData(res);
      })
      .catch(console.error);
    return () => {
      active = false;
    };
  }, []);

  const setOverrideMode = async (
    overrideMode: 'AUTO' | 'FORCE_OPEN' | 'FORCE_CLOSED'
  ) => {
    if (!data || busyMode) return;
    setBusyMode(overrideMode);
    try {
      await apiFetch('/api/branch/status', {
        method: 'PATCH',
        body: JSON.stringify({ overrideMode }),
      });
      await loadDashboard();
    } finally {
      setBusyMode(null);
    }
  };

  const toggleDelayed = async () => {
    if (!data || busyMode) return;
    setBusyMode('DELAYED');
    try {
      await apiFetch('/api/branch/status', {
        method: 'PATCH',
        body: JSON.stringify({ isDelayed: !data.branch.isDelayed }),
      });
      await loadDashboard();
    } finally {
      setBusyMode(null);
    }
  };

  return (
    <div className="space-y-6">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            {data ? (
              <>
                <h1 className="text-2xl font-bold tracking-tight text-slate-900">
                  {data.branch.name} Dashboard
                </h1>
                <p className="mt-0.5 text-sm text-slate-500">
                  {data.branch.city.name} · Manage your daily orders, menu, and cash records.
                </p>
              </>
            ) : (
              <div className="animate-pulse space-y-2">
                <div className="h-7 w-56 rounded-md bg-slate-200" />
                <div className="h-4 w-72 max-w-full rounded bg-slate-100" />
              </div>
            )}
          </div>
          {data ? (
            <div className="flex flex-wrap items-center gap-2">
              <div className="inline-flex w-full rounded-xl border border-slate-200 bg-slate-100 p-1 sm:w-auto">
                {(
                  [
                    { key: 'AUTO', label: 'Following Hours' },
                    { key: 'FORCE_OPEN', label: 'Open Now' },
                    { key: 'FORCE_CLOSED', label: 'Closed Now' },
                  ] as const
                ).map((opt) => {
                  const active = (data.branch.overrideMode ?? 'AUTO') === opt.key;
                  const activeCls =
                    opt.key === 'FORCE_OPEN'
                      ? 'bg-emerald-600 text-white shadow-2xs'
                      : opt.key === 'FORCE_CLOSED'
                        ? 'bg-rose-600 text-white shadow-2xs'
                        : 'bg-slate-900 text-white shadow-2xs';
                  return (
                    <button
                      key={opt.key}
                      type="button"
                      disabled={busyMode !== null}
                      onClick={() => setOverrideMode(opt.key)}
                      className={`inline-flex flex-1 items-center justify-center gap-1.5 rounded-lg px-3.5 py-2 text-xs font-bold transition disabled:cursor-not-allowed disabled:opacity-60 sm:flex-initial ${
                        active ? activeCls : 'text-slate-600 hover:text-slate-900'
                      }`}
                    >
                      {busyMode === opt.key && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
                      {opt.label}
                    </button>
                  );
                })}
              </div>
              <button
                type="button"
                disabled={busyMode !== null}
                onClick={toggleDelayed}
                className={`inline-flex h-10 items-center justify-center gap-1.5 rounded-xl border px-3.5 text-xs font-bold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                  data.branch.isDelayed
                    ? 'border-red-600 bg-red-600 text-white shadow-2xs'
                    : 'border-slate-200 bg-white text-slate-700 hover:bg-slate-50'
                }`}
                title="Shows 'In Hours – Orders May Be Delayed' badge in the customer app when open"
              >
                {busyMode === 'DELAYED' ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <Clock className="h-3.5 w-3.5" />
                )}
                {data.branch.isDelayed ? 'Rush / Delayed ON' : 'Rush / Delayed'}
              </button>
            </div>
          ) : (
            <div className="h-10 w-full animate-pulse rounded-xl bg-slate-200 sm:w-72" />
          )}
        </div>

        {/* KPI Grid */}
        <div className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Today&apos;s Orders
            </div>
            {data ? (
              <div className="mt-2 text-2xl font-extrabold text-slate-900 sm:text-3xl">
                {data.stats.todayOrders}
              </div>
            ) : (
              <KpiCardSkeleton />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Pending Orders
            </div>
            {data ? (
              <div className="mt-2 text-2xl font-extrabold text-amber-600 sm:text-3xl">
                {data.stats.pendingOrders}
              </div>
            ) : (
              <KpiCardSkeleton />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Done / Cancelled
            </div>
            {data ? (
              <div className="mt-2 text-xl font-extrabold text-slate-900 sm:text-2xl">
                {data.stats.completedOrders} / {data.stats.cancelledOrders}
              </div>
            ) : (
              <KpiCardSkeleton />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Today&apos;s Sales
            </div>
            {data ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-emerald-700 sm:text-2xl">
                  ₹{data.stats.dailySales.toLocaleString('en-IN')}
                </div>
                <div className="mt-0.5 text-[11px] text-slate-400">
                  Month: ₹{data.stats.monthlySales.toLocaleString('en-IN')}
                </div>
              </>
            ) : (
              <KpiCardSkeleton withSubtext />
            )}
          </div>
        </div>

        {/* Recent Orders */}
        <div className="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-2xs">
          <div className="flex items-center justify-between border-b border-slate-100 px-5 py-4">
            <h2 className="text-base font-bold text-slate-900">Recent Branch Orders</h2>
            <Link href="/branch/orders" className="text-xs font-semibold text-amber-600 hover:underline">
              Manage orders →
            </Link>
          </div>

          {/* Mobile Cards (< sm) */}
          <div className="divide-y divide-slate-100 sm:hidden">
            {!data &&
              Array.from({ length: 4 }).map((_, idx) => (
                <div key={idx} className="flex animate-pulse items-center justify-between gap-3 p-4">
                  <div className="space-y-1.5">
                    <div className="h-4 w-20 rounded bg-slate-200" />
                    <div className="h-3 w-28 rounded bg-slate-100" />
                  </div>
                  <div className="flex flex-col items-end gap-1.5">
                    <div className="h-4 w-12 rounded bg-slate-200" />
                    <div className="h-5 w-16 rounded-full bg-slate-100" />
                  </div>
                </div>
              ))}
            {data?.recentOrders.map((o) => (
              <div key={o.id} className="flex items-center justify-between gap-3 p-4">
                <div className="min-w-0">
                  <div className="font-bold text-slate-900">{o.orderCode}</div>
                  <div className="truncate text-xs text-slate-500">{o.customer.name}</div>
                </div>
                <div className="flex shrink-0 flex-col items-end gap-1">
                  <span className="text-sm font-bold text-slate-900">₹{o.totalAmount}</span>
                  <StatusBadge status={o.status} />
                </div>
              </div>
            ))}
            {data && data.recentOrders.length === 0 && (
              <div className="py-8 text-center text-sm text-slate-400">
                No orders for your branch yet.
              </div>
            )}
          </div>

          {/* Tablet & Desktop Table (sm+) */}
          <div className="hidden overflow-x-auto sm:block">
            <table className="w-full text-left text-sm">
              <thead>
                <tr className="border-b border-slate-200 bg-slate-50/50 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                  <th className="py-3 pr-3 pl-5">Order</th>
                  <th className="px-3 py-3">Customer</th>
                  <th className="px-3 py-3 text-right">Total</th>
                  <th className="py-3 pr-5 pl-3 text-right">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {!data &&
                  Array.from({ length: 4 }).map((_, idx) => (
                    <tr key={idx} className="animate-pulse">
                      <td className="py-3 pr-3 pl-5"><div className="h-4 w-20 rounded bg-slate-200" /></td>
                      <td className="px-3 py-3"><div className="h-4 w-28 rounded bg-slate-100" /></td>
                      <td className="px-3 py-3"><div className="ml-auto h-4 w-12 rounded bg-slate-200" /></td>
                      <td className="py-3 pr-5 pl-3"><div className="ml-auto h-5 w-16 rounded-full bg-slate-100" /></td>
                    </tr>
                  ))}
                {data?.recentOrders.map((o) => (
                  <tr key={o.id} className="hover:bg-slate-50/70">
                    <td className="py-3 pr-3 pl-5 font-semibold text-slate-900">{o.orderCode}</td>
                    <td className="px-3 py-3 text-slate-600">{o.customer.name}</td>
                    <td className="px-3 py-3 text-right font-bold text-slate-900">
                      ₹{o.totalAmount}
                    </td>
                    <td className="py-3 pr-5 pl-3 text-right">
                      <StatusBadge status={o.status} />
                    </td>
                  </tr>
                ))}
                {data && data.recentOrders.length === 0 && (
                  <tr>
                    <td colSpan={4} className="py-8 text-center text-slate-400">
                      No orders for your branch yet.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>
      </div>
  );
}
