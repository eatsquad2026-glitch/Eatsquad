'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { MessageCircle } from 'lucide-react';
import { StatusBadge } from '@/components/StatusBadge';
import { apiFetch, formatWhatsAppShareUrl } from '@/lib/client-api';

interface OrderRecord {
  id: string;
  orderCode: string;
  status: string;
  paymentStatus: string;
  totalAmount: number;
  deliveryAddress: string;
  contactPhone: string;
  deliveryInstructions: string | null;
  placedAt: string;
  branch: { id: string; name: string; whatsappNumber: string | null };
  customer: { name: string; phone: string | null };
  items: { id: string; itemName: string; quantity: number; lineTotal: number }[];
}

export default function MainAdminOrdersPage() {
  const [orders, setOrders] = useState<OrderRecord[]>([]);
  const [branches, setBranches] = useState<{ id: string; name: string }[]>([]);
  const [branchFilter, setBranchFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [dateFilter, setDateFilter] = useState('');
  const [error, setError] = useState<string | null>(null);

  const loadOrders = useCallback(async () => {
    const params = new URLSearchParams();
    if (branchFilter) params.set('branchId', branchFilter);
    if (statusFilter) params.set('status', statusFilter);
    if (dateFilter) params.set('date', dateFilter);

    const data = await apiFetch<{ orders: OrderRecord[] }>(`/api/admin/orders?${params.toString()}`);
    setOrders(data.orders);
  }, [branchFilter, statusFilter, dateFilter]);

  useEffect(() => {
    apiFetch<{ branches: { id: string; name: string }[] }>('/api/admin/branches')
      .then((d) => setBranches(d.branches))
      .catch(console.error);
  }, []);

  useEffect(() => {
    let active = true;
    const params = new URLSearchParams();
    if (branchFilter) params.set('branchId', branchFilter);
    if (statusFilter) params.set('status', statusFilter);
    if (dateFilter) params.set('date', dateFilter);

    apiFetch<{ orders: OrderRecord[] }>(`/api/admin/orders?${params.toString()}`)
      .then((data) => {
        if (active) setOrders(data.orders);
      })
      .catch((e) => {
        if (active) setError(e.message);
      });
    return () => {
      active = false;
    };
  }, [branchFilter, statusFilter, dateFilter]);

  const updateOrder = async (id: string, payload: Record<string, string>) => {
    setError(null);
    try {
      await apiFetch(`/api/admin/orders/${id}`, {
        method: 'PATCH',
        body: JSON.stringify(payload),
      });
      await loadOrders();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Update failed');
    }
  };

  return (
    <div className="space-y-5">
        <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
          <div>
            <h1 className="text-2xl font-bold tracking-tight text-slate-900">Order Management</h1>
            <p className="mt-0.5 text-sm text-slate-500">
              View, filter, and manage orders across all branches.
            </p>
          </div>
          <div className="grid grid-cols-1 gap-2 sm:grid-cols-3 lg:flex lg:flex-wrap">
            <select
              value={branchFilter}
              onChange={(e) => setBranchFilter(e.target.value)}
              className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm sm:w-auto"
            >
              <option value="">All Branches</option>
              {branches.map((b) => (
                <option key={b.id} value={b.id}>
                  {b.name}
                </option>
              ))}
            </select>
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm sm:w-auto"
            >
              <option value="">All Statuses</option>
              <option value="PLACED">New (Placed)</option>
              <option value="CONFIRMED">Confirmed</option>
              <option value="PREPARING">Preparing</option>
              <option value="READY_FOR_DELIVERY">Ready for Delivery</option>
              <option value="OUT_FOR_DELIVERY">Out for Delivery</option>
              <option value="DELIVERED">Delivered</option>
              <option value="REJECTED">Rejected</option>
              <option value="CANCELLED">Cancelled</option>
            </select>
            <input
              type="date"
              value={dateFilter}
              onChange={(e) => setDateFilter(e.target.value)}
              className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm sm:w-auto"
            />
          </div>
        </div>

        {error && (
          <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-2.5 text-sm text-rose-700">
            {error}
          </div>
        )}

        <div className="space-y-3">
          {orders.map((order) => {
            const waUrl = formatWhatsAppShareUrl({
              orderCode: order.orderCode,
              branchName: order.branch.name,
              customerName: order.customer.name,
              contactPhone: order.contactPhone,
              deliveryAddress: order.deliveryAddress,
              deliveryInstructions: order.deliveryInstructions,
              totalAmount: order.totalAmount,
              items: order.items,
            });

            return (
              <div key={order.id} className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-base font-bold text-slate-900">{order.orderCode}</span>
                      <StatusBadge status={order.status} />
                      <StatusBadge status={order.paymentStatus} />
                    </div>
                    <div className="mt-1 text-sm text-slate-600">
                      <span className="font-semibold text-slate-800">{order.branch.name}</span> ·{' '}
                      {order.customer.name} ({order.contactPhone})
                    </div>
                    <div className="mt-0.5 text-xs text-slate-500">
                      Address: {order.deliveryAddress}
                      {order.deliveryInstructions ? ` · Note: ${order.deliveryInstructions}` : ''}
                    </div>
                  </div>

                  <div className="flex items-center justify-between border-t border-slate-100 pt-2 sm:block sm:border-t-0 sm:pt-0 sm:text-right">
                    <div className="text-lg font-extrabold text-slate-900">₹{order.totalAmount}</div>
                    <div className="text-xs text-slate-400">
                      {new Date(order.placedAt).toLocaleString('en-IN')}
                    </div>
                  </div>
                </div>

                <div className="mt-3 flex flex-wrap gap-2 border-t border-slate-100 pt-3 text-xs text-slate-700">
                  {order.items.map((item) => (
                    <span key={item.id} className="rounded-md bg-slate-100 px-2.5 py-1 font-medium">
                      {item.itemName} × {item.quantity} (₹{item.lineTotal})
                    </span>
                  ))}
                </div>

                <div className="mt-4 flex flex-wrap items-center gap-2">
                  {order.status === 'PLACED' && (
                    <>
                      <button
                        type="button"
                        onClick={() => updateOrder(order.id, { status: 'CONFIRMED' })}
                        className="rounded-lg bg-amber-400 px-3.5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500 sm:py-1.5"
                      >
                        Accept Order
                      </button>
                      <button
                        type="button"
                        onClick={() => updateOrder(order.id, { status: 'REJECTED', reason: 'Rejected by admin' })}
                        className="rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2 text-xs font-semibold text-rose-700 hover:bg-rose-100 sm:py-1.5"
                      >
                        Reject
                      </button>
                    </>
                  )}
                  {order.status === 'CONFIRMED' && (
                    <button
                      type="button"
                      onClick={() => updateOrder(order.id, { status: 'PREPARING' })}
                      className="rounded-lg bg-indigo-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-indigo-700 sm:py-1.5"
                    >
                      Mark Preparing
                    </button>
                  )}
                  {order.status === 'PREPARING' && (
                    <button
                      type="button"
                      onClick={() => updateOrder(order.id, { status: 'READY_FOR_DELIVERY' })}
                      className="rounded-lg bg-purple-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-purple-700 sm:py-1.5"
                    >
                      Ready for Delivery
                    </button>
                  )}
                  {order.status === 'READY_FOR_DELIVERY' && (
                    <button
                      type="button"
                      onClick={() => updateOrder(order.id, { status: 'OUT_FOR_DELIVERY' })}
                      className="rounded-lg bg-cyan-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-cyan-700 sm:py-1.5"
                    >
                      Out for Delivery
                    </button>
                  )}
                  {order.status === 'OUT_FOR_DELIVERY' && (
                    <button
                      type="button"
                      onClick={() => updateOrder(order.id, { status: 'DELIVERED' })}
                      className="rounded-lg bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-emerald-700 sm:py-1.5"
                    >
                      Mark Delivered
                    </button>
                  )}
                  {['CONFIRMED', 'PREPARING'].includes(order.status) && (
                    <button
                      type="button"
                      onClick={() => updateOrder(order.id, { status: 'CANCELLED', reason: 'Cancelled by admin' })}
                      className="rounded-lg border border-slate-300 px-3.5 py-2 text-xs font-medium text-slate-600 hover:bg-slate-100 sm:py-1.5"
                    >
                      Cancel Order
                    </button>
                  )}
                  {order.paymentStatus === 'PENDING' &&
                    !['REJECTED', 'CANCELLED'].includes(order.status) && (
                      <button
                        type="button"
                        onClick={() => updateOrder(order.id, { paymentStatus: 'COLLECTED' })}
                        className="rounded-lg border border-emerald-300 bg-emerald-50 px-3.5 py-2 text-xs font-semibold text-emerald-800 hover:bg-emerald-100 sm:py-1.5"
                      >
                        Confirm COD Collected
                      </button>
                    )}

                  <a
                    href={waUrl}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex w-full items-center justify-center gap-1.5 rounded-lg bg-[#25D366] px-3.5 py-2 text-xs font-bold text-white hover:opacity-90 sm:ml-auto sm:w-auto sm:py-1.5"
                  >
                    <MessageCircle className="h-3.5 w-3.5" />
                    Share on WhatsApp
                  </a>
                </div>
              </div>
            );
          })}

          {orders.length === 0 && (
            <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-400">
              No orders match your current filters.
            </div>
          )}
      </div>
    </div>
  );
}
