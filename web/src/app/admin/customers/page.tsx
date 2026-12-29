'use client';

import React, { useEffect, useState } from 'react';
import { BadgeCheck, Users, X } from 'lucide-react';
import { StatusBadge } from '@/components/StatusBadge';
import { apiFetch } from '@/lib/client-api';

interface CustomerRow {
  id: string;
  name: string;
  email: string;
  phone: string | null;
  phoneVerified?: boolean;
  isActive: boolean;
  emailVerified: boolean;
  createdAt: string;
  _count: { orders: number };
}

interface CustomerDetail {
  id: string;
  name: string;
  email: string;
  phone: string | null;
  orders: {
    id: string;
    orderCode: string;
    totalAmount: number;
    status: string;
    placedAt: string;
    branch: { name: string };
  }[];
}

export default function MainAdminCustomersPage() {
  const [customers, setCustomers] = useState<CustomerRow[]>([]);
  const [loading, setLoading] = useState(true);
  const [selectedCustomer, setSelectedCustomer] = useState<CustomerDetail | null>(null);

  const loadCustomers = async () => {
    const res = await apiFetch<{ customers: CustomerRow[] }>('/api/admin/customers');
    setCustomers(res.customers);
  };

  useEffect(() => {
    let active = true;
    apiFetch<{ customers: CustomerRow[] }>('/api/admin/customers')
      .then((res) => {
        if (active) setCustomers(res.customers);
      })
      .catch(console.error)
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const toggleStatus = async (c: CustomerRow) => {
    await apiFetch(`/api/admin/customers/${c.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isActive: !c.isActive }),
    });
    await loadCustomers();
  };

  const viewOrders = async (id: string) => {
    const res = await apiFetch<{ customer: CustomerDetail }>(`/api/admin/customers/${id}`);
    setSelectedCustomer(res.customer);
  };

  return (
    <div className="space-y-5">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">Customer Management</h1>
          <p className="mt-0.5 text-sm text-slate-500">
            View registered customers, order history, and account status.
          </p>
        </div>

        <div className="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-2xs">
          {/* Mobile Cards (< md) */}
          <div className="divide-y divide-slate-100 md:hidden">
            {loading &&
              Array.from({ length: 4 }).map((_, idx) => (
                <div key={idx} className="animate-pulse space-y-3 p-4">
                  <div className="flex items-start justify-between gap-2">
                    <div className="space-y-1.5">
                      <div className="h-4 w-32 rounded bg-slate-200" />
                      <div className="h-3 w-44 rounded bg-slate-100" />
                    </div>
                    <div className="h-5 w-16 rounded-full bg-slate-100" />
                  </div>
                  <div className="flex items-center justify-between pt-1">
                    <div className="h-3 w-16 rounded bg-slate-100" />
                    <div className="flex gap-1.5">
                      <div className="h-7 w-24 rounded-lg bg-slate-100" />
                      <div className="h-7 w-20 rounded-lg bg-slate-100" />
                    </div>
                  </div>
                </div>
              ))}
            {!loading &&
              customers.map((c) => (
              <div key={c.id} className="space-y-3 p-4">
                <div className="flex items-start justify-between gap-2">
                  <div className="min-w-0">
                    <div className="truncate font-bold text-slate-900">{c.name}</div>
                    <div className="truncate text-xs text-slate-500">{c.email}</div>
                    {c.phone && (
                      <div className="mt-0.5 flex items-center gap-1.5 text-xs text-slate-600">
                        <span>+91 {c.phone}</span>
                        {c.phoneVerified && (
                          <span className="inline-flex items-center gap-0.5 rounded-full bg-emerald-50 px-1.5 py-0.5 text-[10px] font-bold text-emerald-700 ring-1 ring-emerald-200">
                            <BadgeCheck className="h-3 w-3" /> Verified
                          </span>
                        )}
                      </div>
                    )}
                  </div>
                  <span
                    className={`shrink-0 rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                      c.isActive ? 'bg-emerald-100 text-emerald-800' : 'bg-rose-100 text-rose-700'
                    }`}
                  >
                    {c.isActive ? 'Active' : 'Deactivated'}
                  </span>
                </div>
                <div className="flex items-center justify-between gap-2 pt-1">
                  <span className="text-xs font-medium text-slate-500">
                    {c._count.orders} {c._count.orders === 1 ? 'order' : 'orders'}
                  </span>
                  <div className="flex items-center gap-1.5">
                    <button
                      type="button"
                      onClick={() => viewOrders(c.id)}
                      className="rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700"
                    >
                      Order History
                    </button>
                    <button
                      type="button"
                      onClick={() => toggleStatus(c)}
                      className="rounded-lg border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs font-semibold text-slate-700"
                    >
                      {c.isActive ? 'Deactivate' : 'Activate'}
                    </button>
                  </div>
                </div>
              </div>
            ))}
            {!loading && customers.length === 0 && (
              <div className="py-10 text-center px-4">
                <Users className="mx-auto h-8 w-8 text-slate-300" />
                <div className="mt-2 text-sm font-semibold text-slate-700">
                  No registered customers yet
                </div>
              </div>
            )}
          </div>

          {/* Desktop Table (md+) */}
          <div className="hidden overflow-x-auto md:block">
            <table className="w-full border-collapse text-left text-sm">
              <thead>
                <tr className="border-b border-slate-200 bg-slate-50/50 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                  <th className="py-3.5 pr-4 pl-5">Name</th>
                  <th className="px-4 py-3.5">Email</th>
                  <th className="px-4 py-3.5">Phone</th>
                  <th className="px-4 py-3.5 text-center">Orders</th>
                  <th className="px-4 py-3.5 text-center">Status</th>
                  <th className="py-3.5 pr-5 pl-4 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {loading &&
                  Array.from({ length: 5 }).map((_, idx) => (
                    <tr key={idx} className="animate-pulse">
                      <td className="py-3.5 pr-4 pl-5"><div className="h-4 w-28 rounded bg-slate-200" /></td>
                      <td className="px-4 py-3.5"><div className="h-4 w-44 rounded bg-slate-100" /></td>
                      <td className="px-4 py-3.5"><div className="h-4 w-24 rounded bg-slate-100" /></td>
                      <td className="px-4 py-3.5"><div className="mx-auto h-4 w-8 rounded bg-slate-100" /></td>
                      <td className="px-4 py-3.5"><div className="mx-auto h-5 w-16 rounded-full bg-slate-100" /></td>
                      <td className="py-3.5 pr-5 pl-4"><div className="ml-auto h-7 w-40 rounded-lg bg-slate-100" /></td>
                    </tr>
                  ))}
                {!loading &&
                  customers.map((c) => (
                  <tr key={c.id} className="hover:bg-slate-50/70">
                    <td className="py-3.5 pr-4 pl-5 font-semibold text-slate-900">{c.name}</td>
                    <td className="px-4 py-3.5 text-slate-600">{c.email}</td>
                    <td className="px-4 py-3.5 text-slate-600">
                      {c.phone ? (
                        <div className="inline-flex items-center gap-1.5">
                          <span className="font-medium text-slate-800">+91 {c.phone}</span>
                          {c.phoneVerified ? (
                            <span className="inline-flex items-center gap-0.5 rounded-full bg-emerald-50 px-2 py-0.5 text-[10.5px] font-bold text-emerald-700 ring-1 ring-emerald-200">
                              <BadgeCheck className="h-3 w-3" /> Verified
                            </span>
                          ) : (
                            <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[10.5px] font-semibold text-amber-700">
                              Unverified
                            </span>
                          )}
                        </div>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td className="px-4 py-3.5 text-center font-semibold">{c._count.orders}</td>
                    <td className="px-4 py-3.5 text-center">
                      <span
                        className={`inline-flex rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          c.isActive ? 'bg-emerald-100 text-emerald-800' : 'bg-rose-100 text-rose-700'
                        }`}
                      >
                        {c.isActive ? 'Active' : 'Deactivated'}
                      </span>
                    </td>
                    <td className="py-3.5 pr-5 pl-4 text-right">
                      <div className="inline-flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => viewOrders(c.id)}
                          className="rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-50"
                        >
                          Order History
                        </button>
                        <button
                          type="button"
                          onClick={() => toggleStatus(c)}
                          className="rounded-lg border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-100"
                        >
                          {c.isActive ? 'Deactivate' : 'Activate'}
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
                {!loading && customers.length === 0 && (
                  <tr>
                    <td colSpan={6} className="py-10 text-center text-slate-400">
                      No registered customers yet.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>

        {selectedCustomer && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <div className="flex max-h-[90dvh] w-full max-w-lg flex-col overflow-hidden rounded-2xl bg-white shadow-2xl">
              <div className="flex shrink-0 items-center justify-between border-b border-slate-200 px-5 py-4 sm:px-6">
                <div className="min-w-0 pr-3">
                  <h3 className="truncate text-base font-bold text-slate-900">
                    {selectedCustomer.name} — Order History
                  </h3>
                  <p className="truncate text-xs text-slate-500">{selectedCustomer.email}</p>
                </div>
                <button
                  type="button"
                  onClick={() => setSelectedCustomer(null)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-2.5 overflow-y-auto px-5 py-5 sm:px-6">
                {selectedCustomer.orders.map((o) => (
                  <div
                    key={o.id}
                    className="flex flex-col gap-2 rounded-xl border border-slate-200 p-3.5 text-sm sm:flex-row sm:items-center sm:justify-between"
                  >
                    <div>
                      <div className="font-semibold text-slate-900">
                        {o.orderCode} · {o.branch.name}
                      </div>
                      <div className="text-xs text-slate-400">
                        {new Date(o.placedAt).toLocaleString('en-IN')}
                      </div>
                    </div>
                    <div className="flex items-center justify-between gap-2.5 sm:justify-end">
                      <span className="font-bold text-slate-900">₹{o.totalAmount}</span>
                      <StatusBadge status={o.status} />
                    </div>
                  </div>
                ))}
                {selectedCustomer.orders.length === 0 && (
                  <p className="py-6 text-center text-sm text-slate-400">
                    No orders placed by this customer.
                  </p>
                )}
              </div>
            </div>
          </div>
        )}
      </div>
  );
}
