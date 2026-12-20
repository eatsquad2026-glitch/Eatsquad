'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { StatusBadge } from '@/components/StatusBadge';
import { apiFetch } from '@/lib/client-api';

interface DashboardData {
  stats: {
    orders: number;
    branches: number;
    customers: number;
    totalSales: number;
  };
  recentOrders: {
    id: string;
    orderCode: string;
    status: string;
    totalAmount: number;
    placedAt: string;
    branch: { name: string };
    customer: { name: string };
  }[];
  branchOverview: {
    branchId: string;
    branchName: string;
    orderCount: number;
    totalSales: number;
  }[];
}

export default function MainAdminDashboard() {
  const [data, setData] = useState<DashboardData | null>(null);

  useEffect(() => {
    apiFetch<DashboardData>('/api/admin/dashboard').then(setData).catch(console.error);
  }, []);

  return (
    <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">Business Dashboard</h1>
          <p className="mt-0.5 text-sm text-slate-500">
            Platform-wide overview across all restaurant branches.
          </p>
        </div>

        {/* KPI Cards */}
        <div className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">Orders</div>
            {data ? (
              <div className="mt-2 text-2xl font-extrabold text-slate-900 sm:text-3xl">
                {data.stats.orders}
              </div>
            ) : (
              <div className="mt-3 h-8 w-16 animate-pulse rounded-md bg-slate-200" />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Active Branches
            </div>
            {data ? (
              <div className="mt-2 text-2xl font-extrabold text-slate-900 sm:text-3xl">
                {data.stats.branches}
              </div>
            ) : (
              <div className="mt-3 h-8 w-16 animate-pulse rounded-md bg-slate-200" />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Customers
            </div>
            {data ? (
              <div className="mt-2 text-2xl font-extrabold text-slate-900 sm:text-3xl">
                {data.stats.customers}
              </div>
            ) : (
              <div className="mt-3 h-8 w-16 animate-pulse rounded-md bg-slate-200" />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">
              Delivered Sales
            </div>
            {data ? (
              <div className="mt-2 truncate text-2xl font-extrabold text-emerald-700 sm:text-3xl">
                ₹{data.stats.totalSales.toLocaleString('en-IN')}
              </div>
            ) : (
              <div className="mt-3 h-8 w-24 animate-pulse rounded-md bg-slate-200" />
            )}
          </div>
        </div>

        <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
          {/* Recent Orders */}
          <div className="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-2xs lg:col-span-2">
            <div className="flex items-center justify-between border-b border-slate-100 px-5 py-4">
              <h2 className="text-base font-bold text-slate-900">Recent Orders</h2>
              <Link href="/admin/orders" className="text-xs font-semibold text-amber-600 hover:underline">
                View all orders →
              </Link>
            </div>

            {/* Mobile Cards (< sm) */}
            <div className="divide-y divide-slate-100 sm:hidden">
              {!data &&
                Array.from({ length: 4 }).map((_, idx) => (
                  <div key={idx} className="flex animate-pulse items-center justify-between gap-3 p-4">
                    <div className="space-y-1.5">
                      <div className="h-4 w-20 rounded bg-slate-200" />
                      <div className="h-3 w-36 rounded bg-slate-100" />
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
                    <div className="truncate text-xs text-slate-500">
                      {o.branch.name} · {o.customer.name}
                    </div>
                  </div>
                  <div className="flex shrink-0 flex-col items-end gap-1">
                    <span className="text-sm font-bold text-slate-900">₹{o.totalAmount}</span>
                    <StatusBadge status={o.status} />
                  </div>
                </div>
              ))}
              {data && data.recentOrders.length === 0 && (
                <div className="py-8 text-center text-sm text-slate-400">No orders recorded yet.</div>
              )}
            </div>

            {/* Tablet & Desktop Table (sm+) */}
            <div className="hidden overflow-x-auto sm:block">
              <table className="w-full text-left text-sm">
                <thead>
                  <tr className="border-b border-slate-200 bg-slate-50/50 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                    <th className="py-3 pr-3 pl-5">Order</th>
                    <th className="px-3 py-3">Branch</th>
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
                        <td className="px-3 py-3"><div className="h-4 w-24 rounded bg-slate-100" /></td>
                        <td className="px-3 py-3"><div className="ml-auto h-4 w-12 rounded bg-slate-200" /></td>
                        <td className="py-3 pr-5 pl-3"><div className="ml-auto h-5 w-16 rounded-full bg-slate-100" /></td>
                      </tr>
                    ))}
                  {data?.recentOrders.map((o) => (
                    <tr key={o.id} className="hover:bg-slate-50/70">
                      <td className="py-3 pr-3 pl-5 font-semibold text-slate-900">{o.orderCode}</td>
                      <td className="px-3 py-3 text-slate-600">{o.branch.name}</td>
                      <td className="px-3 py-3 text-slate-600">{o.customer.name}</td>
                      <td className="px-3 py-3 text-right font-semibold text-slate-900">
                        ₹{o.totalAmount}
                      </td>
                      <td className="py-3 pr-5 pl-3 text-right">
                        <StatusBadge status={o.status} />
                      </td>
                    </tr>
                  ))}
                  {data && data.recentOrders.length === 0 && (
                    <tr>
                      <td colSpan={5} className="py-8 text-center text-slate-400">
                        No orders recorded yet.
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>

          {/* Branch-wise Sales Overview */}
          <div className="rounded-xl border border-slate-200 bg-white p-5 shadow-2xs">
            <h2 className="mb-4 text-base font-bold text-slate-900">Branch Sales Overview</h2>
            <div className="space-y-3">
              {!data &&
                Array.from({ length: 4 }).map((_, idx) => (
                  <div
                    key={idx}
                    className="flex animate-pulse items-center justify-between gap-2 rounded-xl bg-slate-50 px-3.5 py-3"
                  >
                    <div className="space-y-1.5">
                      <div className="h-4 w-28 rounded bg-slate-200" />
                      <div className="h-3 w-16 rounded bg-slate-100" />
                    </div>
                    <div className="h-4 w-14 rounded bg-slate-200" />
                  </div>
                ))}
              {data?.branchOverview.map((b) => (
                <div
                  key={b.branchId}
                  className="flex items-center justify-between gap-2 rounded-xl bg-slate-50 px-3.5 py-3"
                >
                  <div className="min-w-0">
                    <div className="truncate text-sm font-semibold text-slate-800">
                      {b.branchName}
                    </div>
                    <div className="text-xs text-slate-500">{b.orderCount} orders</div>
                  </div>
                  <div className="shrink-0 text-sm font-bold text-slate-900">
                    ₹{b.totalSales.toLocaleString('en-IN')}
                  </div>
                </div>
              ))}
              {data && data.branchOverview.length === 0 && (
                <p className="text-sm text-slate-400">No branch sales data yet.</p>
              )}
            </div>
          </div>
      </div>
    </div>
  );
}
