'use client';

import React, { useEffect, useState } from 'react';
import { Check, Copy, ExternalLink, Loader2, MapPin, MessageCircle } from 'lucide-react';
import { StatusBadge } from '@/components/StatusBadge';
import { OrderCardSkeleton } from '@/components/Skeleton';
import {
  apiFetch,
  formatWhatsAppMessage,
  formatWhatsAppShareUrl,
  parseDeliveryInstructions,
} from '@/lib/client-api';

interface BranchOrder {
  id: string;
  orderCode: string;
  status: string;
  paymentStatus: string;
  totalAmount: number;
  deliveryAddress: string;
  contactPhone: string;
  deliveryInstructions: string | null;
  placedAt: string;
  branch: { name: string };
  customer: { name: string };
  items: { id: string; itemName: string; quantity: number; lineTotal: number }[];
}

export default function BranchOrdersPage() {
  const [orders, setOrders] = useState<BranchOrder[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [copiedId, setCopiedId] = useState<string | null>(null);
  const [busyActionByOrder, setBusyActionByOrder] = useState<Record<string, string>>({});

  const handleCopyMessage = async (orderId: string, message: string) => {
    try {
      await navigator.clipboard.writeText(message);
      setCopiedId(orderId);
      setTimeout(() => {
        setCopiedId((current) => (current === orderId ? null : current));
      }, 2000);
    } catch {
      setError('Could not copy message to clipboard.');
    }
  };

  useEffect(() => {
    let active = true;
    const query = statusFilter ? `?status=${statusFilter}` : '';
    apiFetch<{ orders: BranchOrder[] }>(`/api/branch/orders${query}`)
      .then((res) => {
        if (active) setOrders(res.orders);
      })
      .catch((e) => {
        if (active) setError(e.message);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [statusFilter]);

  const updateOrder = async (id: string, payload: Record<string, string>) => {
    const actionKey = payload.status ?? payload.paymentStatus ?? 'update';
    if (busyActionByOrder[id]) return;
    setBusyActionByOrder((prev) => ({ ...prev, [id]: actionKey }));
    setError(null);
    try {
      const res = await apiFetch<{ order: Partial<BranchOrder> & { id: string } }>(
        `/api/branch/orders/${id}`,
        {
          method: 'PATCH',
          body: JSON.stringify(payload),
        }
      );
      setOrders((prev) => {
        const next = prev.map((o) =>
          o.id === id
            ? {
                ...o,
                ...res.order,
                branch: res.order.branch ? { ...o.branch, ...res.order.branch } : o.branch,
                customer: res.order.customer
                  ? { ...o.customer, ...res.order.customer }
                  : o.customer,
                items: res.order.items ?? o.items,
              }
            : o
        );
        if (statusFilter) {
          return next.filter((o) => o.status === statusFilter);
        }
        return next;
      });
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Update failed');
    } finally {
      setBusyActionByOrder((prev) => {
        const copy = { ...prev };
        delete copy[id];
        return copy;
      });
    }
  };

  return (
    <div className="space-y-5">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold tracking-tight text-slate-900">Branch Orders</h1>
            <p className="mt-0.5 text-sm text-slate-500">
              Accept incoming orders, update preparation status, and confirm COD collection.
            </p>
          </div>
          <select
            value={statusFilter}
            onChange={(e) => {
              setLoading(true);
              setStatusFilter(e.target.value);
            }}
            className="w-full rounded-lg border border-slate-300 bg-white px-3.5 py-2.5 text-sm sm:w-auto sm:py-2"
          >
            <option value="">All Orders</option>
            <option value="PLACED">New</option>
            <option value="CONFIRMED">Confirmed</option>
            <option value="PREPARING">Preparing</option>
            <option value="READY_FOR_DELIVERY">Ready for Delivery</option>
            <option value="OUT_FOR_DELIVERY">Out for Delivery</option>
            <option value="DELIVERED">Delivered</option>
            <option value="REJECTED">Rejected</option>
            <option value="CANCELLED">Cancelled</option>
          </select>
        </div>

        {error && (
          <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-2.5 text-sm text-rose-700">
            {error}
          </div>
        )}

        <div className="space-y-3">
          {loading &&
            Array.from({ length: 3 }).map((_, idx) => (
              <OrderCardSkeleton key={idx} />
            ))}

          {!loading && orders.map((order) => {
            const waPayload = {
              orderCode: order.orderCode,
              branchName: order.branch.name,
              customerName: order.customer.name,
              contactPhone: order.contactPhone,
              deliveryAddress: order.deliveryAddress,
              deliveryInstructions: order.deliveryInstructions,
              totalAmount: order.totalAmount,
              items: order.items,
            };
            const waMessage = formatWhatsAppMessage(waPayload);
            const waUrl = formatWhatsAppShareUrl(waPayload);
            const isCopied = copiedId === order.id;
            const parsedNotes = parseDeliveryInstructions(
              order.deliveryInstructions
            );

            return (
              <div key={order.id} className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-base font-bold text-slate-900">{order.orderCode}</span>
                      <StatusBadge status={order.status} />
                      <StatusBadge status={order.paymentStatus} />
                      {parsedNotes.payMode && (
                        <span className="rounded-full border border-indigo-200 bg-indigo-50 px-2.5 py-0.5 text-xs font-semibold text-indigo-700">
                          {parsedNotes.payMode}
                        </span>
                      )}
                    </div>
                    <div className="mt-1 text-sm text-slate-700">
                      {order.customer.name} · {order.contactPhone}
                    </div>
                    <div className="mt-0.5 flex flex-wrap items-center gap-2 text-xs text-slate-500">
                      <span>
                        {order.deliveryAddress}
                        {parsedNotes.cleanNotes ? ` · Note: ${parsedNotes.cleanNotes}` : ''}
                      </span>
                      {parsedNotes.mapPin && (
                        <a
                          href={parsedNotes.mapPin}
                          target="_blank"
                          rel="noreferrer"
                          className="inline-flex items-center gap-1 rounded-md border border-blue-200 bg-blue-50 px-2 py-0.5 text-[11px] font-bold text-blue-700 hover:bg-blue-100"
                        >
                          <MapPin className="h-3 w-3" />
                          Open Map Pin
                          <ExternalLink className="h-2.5 w-2.5" />
                        </a>
                      )}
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
                        disabled={Boolean(busyActionByOrder[order.id])}
                        onClick={() => updateOrder(order.id, { status: 'CONFIRMED' })}
                        className="inline-flex items-center gap-1.5 rounded-lg bg-amber-400 px-3.5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                      >
                        {busyActionByOrder[order.id] === 'CONFIRMED' && (
                          <Loader2 className="h-3.5 w-3.5 animate-spin" />
                        )}
                        {busyActionByOrder[order.id] === 'CONFIRMED' ? 'Confirming...' : 'Confirm Order'}
                      </button>
                      <button
                        type="button"
                        disabled={Boolean(busyActionByOrder[order.id])}
                        onClick={() => updateOrder(order.id, { status: 'REJECTED', reason: 'Rejected by branch' })}
                        className="inline-flex items-center gap-1.5 rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2 text-xs font-semibold text-rose-700 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                      >
                        {busyActionByOrder[order.id] === 'REJECTED' && (
                          <Loader2 className="h-3.5 w-3.5 animate-spin" />
                        )}
                        {busyActionByOrder[order.id] === 'REJECTED' ? 'Rejecting...' : 'Reject'}
                      </button>
                    </>
                  )}
                  {order.status === 'CONFIRMED' && (
                    <button
                      type="button"
                      disabled={Boolean(busyActionByOrder[order.id])}
                      onClick={() => updateOrder(order.id, { status: 'PREPARING' })}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-indigo-600 px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                    >
                      {busyActionByOrder[order.id] === 'PREPARING' && (
                        <Loader2 className="h-3.5 w-3.5 animate-spin" />
                      )}
                      {busyActionByOrder[order.id] === 'PREPARING' ? 'Updating...' : 'Start Preparing'}
                    </button>
                  )}
                  {order.status === 'PREPARING' && (
                    <button
                      type="button"
                      disabled={Boolean(busyActionByOrder[order.id])}
                      onClick={() => updateOrder(order.id, { status: 'READY_FOR_DELIVERY' })}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-purple-600 px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                    >
                      {busyActionByOrder[order.id] === 'READY_FOR_DELIVERY' && (
                        <Loader2 className="h-3.5 w-3.5 animate-spin" />
                      )}
                      {busyActionByOrder[order.id] === 'READY_FOR_DELIVERY' ? 'Updating...' : 'Ready for Delivery'}
                    </button>
                  )}
                  {order.status === 'READY_FOR_DELIVERY' && (
                    <button
                      type="button"
                      disabled={Boolean(busyActionByOrder[order.id])}
                      onClick={() => updateOrder(order.id, { status: 'OUT_FOR_DELIVERY' })}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-cyan-600 px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                    >
                      {busyActionByOrder[order.id] === 'OUT_FOR_DELIVERY' && (
                        <Loader2 className="h-3.5 w-3.5 animate-spin" />
                      )}
                      {busyActionByOrder[order.id] === 'OUT_FOR_DELIVERY' ? 'Updating...' : 'Out for Delivery'}
                    </button>
                  )}
                  {order.status === 'OUT_FOR_DELIVERY' && (
                    <button
                      type="button"
                      disabled={Boolean(busyActionByOrder[order.id])}
                      onClick={() => updateOrder(order.id, { status: 'DELIVERED' })}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                    >
                      {busyActionByOrder[order.id] === 'DELIVERED' && (
                        <Loader2 className="h-3.5 w-3.5 animate-spin" />
                      )}
                      {busyActionByOrder[order.id] === 'DELIVERED' ? 'Updating...' : 'Mark Delivered'}
                    </button>
                  )}
                  {order.paymentStatus === 'PENDING' &&
                    !['REJECTED', 'CANCELLED'].includes(order.status) && (
                      <button
                        type="button"
                        disabled={Boolean(busyActionByOrder[order.id])}
                        onClick={() => updateOrder(order.id, { paymentStatus: 'COLLECTED' })}
                        className="inline-flex items-center gap-1.5 rounded-lg border border-emerald-300 bg-emerald-50 px-3.5 py-2 text-xs font-semibold text-emerald-800 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
                      >
                        {busyActionByOrder[order.id] === 'COLLECTED' && (
                          <Loader2 className="h-3.5 w-3.5 animate-spin" />
                        )}
                        {busyActionByOrder[order.id] === 'COLLECTED' ? 'Saving...' : 'Confirm COD Cash Collected'}
                      </button>
                    )}

                  <div className="flex w-full flex-col gap-2 sm:ml-auto sm:w-auto sm:flex-row sm:items-center">
                    <button
                      type="button"
                      onClick={() => handleCopyMessage(order.id, waMessage)}
                      className={`inline-flex w-full items-center justify-center gap-1.5 rounded-lg border px-3.5 py-2 text-xs font-semibold transition sm:w-auto sm:py-1.5 ${
                        isCopied
                          ? 'border-emerald-300 bg-emerald-50 text-emerald-700'
                          : 'border-slate-300 bg-white text-slate-700 hover:bg-slate-50'
                      }`}
                    >
                      {isCopied ? (
                        <>
                          <Check className="h-3.5 w-3.5" />
                          Copied!
                        </>
                      ) : (
                        <>
                          <Copy className="h-3.5 w-3.5" />
                          Copy Message
                        </>
                      )}
                    </button>
                    <a
                      href={waUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="inline-flex w-full items-center justify-center gap-1.5 rounded-lg bg-[#25D366] px-3.5 py-2 text-xs font-bold text-white hover:opacity-90 sm:w-auto sm:py-1.5"
                    >
                      <MessageCircle className="h-3.5 w-3.5" />
                      Share on WhatsApp
                    </a>
                  </div>
                </div>
              </div>
            );
          })}

          {!loading && orders.length === 0 && (
            <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-400">
              No branch orders found.
            </div>
          )}
        </div>
      </div>
  );
}
