'use client';

import React, { useEffect, useMemo, useState } from 'react';
import { Check, Copy, ExternalLink, Layers, Loader2, MapPin, MessageCircle, Pencil, UtensilsCrossed } from 'lucide-react';
import { StatusBadge } from '@/components/StatusBadge';
import { OrderCardSkeleton } from '@/components/Skeleton';
import {
  apiFetch,
  formatGroupedWhatsAppMessage,
  formatGroupedWhatsAppShareUrl,
  formatWhatsAppMessage,
  formatWhatsAppShareUrl,
  parseDeliveryInstructions,
} from '@/lib/client-api';

interface OrderRecord {
  id: string;
  orderCode: string;
  groupCode: string | null;
  status: string;
  paymentStatus: string;
  subtotal: number;
  deliveryCharge: number;
  totalAmount: number;
  deliveryAddress: string;
  contactPhone: string;
  deliveryInstructions: string | null;
  placedAt: string;
  branch: { id: string; name: string; whatsappNumber: string | null; imageUrl?: string | null };
  customer: { name: string; phone: string | null };
  items: {
    id: string;
    itemName: string;
    unitPrice?: number;
    quantity: number;
    lineTotal: number;
    menuItem?: { imageUrl: string | null } | null;
  }[];
}

interface OrderCardGroup {
  key: string;
  groupCode: string | null;
  orders: OrderRecord[];
}

export default function MainAdminOrdersPage() {
  const [orders, setOrders] = useState<OrderRecord[]>([]);
  const [branches, setBranches] = useState<{ id: string; name: string }[]>([]);
  const [branchFilter, setBranchFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [dateFilter, setDateFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const [editingPriceId, setEditingPriceId] = useState<string | null>(null);
  const [editItemPrices, setEditItemPrices] = useState<Record<string, string>>({});
  const [editDelivery, setEditDelivery] = useState('');
  const [savingPrice, setSavingPrice] = useState(false);
  const [busyActionByOrder, setBusyActionByOrder] = useState<Record<string, string>>({});

  const openPriceEditor = (order: OrderRecord) => {
    const initialMap: Record<string, string> = {};
    for (const item of order.items) {
      const unit =
        item.unitPrice ??
        (item.quantity > 0 ? Math.round(item.lineTotal / item.quantity) : 0);
      initialMap[item.id] = String(unit);
    }
    setEditingPriceId(order.id);
    setEditItemPrices(initialMap);
    setEditDelivery(String(order.deliveryCharge));
    setError(null);
  };

  const handleSavePrice = async (order: OrderRecord) => {
    const del = Math.round(Number(editDelivery));
    if (!Number.isFinite(del) || del < 0) {
      setError('Please enter a valid non-negative delivery fee.');
      return;
    }
    const itemsPayload: { id: string; unitPrice: number }[] = [];
    for (const item of order.items) {
      const raw = editItemPrices[item.id] ?? '0';
      const unit = Math.round(Number(raw));
      if (!Number.isFinite(unit) || unit < 0) {
        setError(`Invalid price for "${item.itemName}".`);
        return;
      }
      itemsPayload.push({ id: item.id, unitPrice: unit });
    }

    setSavingPrice(true);
    setError(null);
    try {
      const res = await apiFetch<{ order: Partial<OrderRecord> & { id: string } }>(
        `/api/admin/orders/${order.id}`,
        {
          method: 'PATCH',
          body: JSON.stringify({
            items: itemsPayload,
            deliveryCharge: del,
          }),
        }
      );
      setEditingPriceId(null);
      setOrders((prev) =>
        prev.map((o) =>
          o.id === order.id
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
        )
      );
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to update price');
    } finally {
      setSavingPrice(false);
    }
  };

  const handleCopyMessage = async (key: string, message: string) => {
    try {
      await navigator.clipboard.writeText(message);
      setCopiedKey(key);
      setTimeout(() => {
        setCopiedKey((current) => (current === key ? null : current));
      }, 2000);
    } catch {
      setError('Could not copy message to clipboard.');
    }
  };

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
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [branchFilter, statusFilter, dateFilter]);

  const groupedCards = useMemo<OrderCardGroup[]>(() => {
    const result: OrderCardGroup[] = [];
    const byGroup = new Map<string, OrderCardGroup>();

    for (const order of orders) {
      if (order.groupCode) {
        const existing = byGroup.get(order.groupCode);
        if (existing) {
          existing.orders.push(order);
        } else {
          const entry: OrderCardGroup = {
            key: order.groupCode,
            groupCode: order.groupCode,
            orders: [order],
          };
          byGroup.set(order.groupCode, entry);
          result.push(entry);
        }
      } else {
        result.push({
          key: order.id,
          groupCode: null,
          orders: [order],
        });
      }
    }

    return result;
  }, [orders]);

  const updateOrder = async (id: string, payload: Record<string, string>) => {
    const actionKey = payload.status ?? payload.paymentStatus ?? 'update';
    if (busyActionByOrder[id]) return;
    setBusyActionByOrder((prev) => ({ ...prev, [id]: actionKey }));
    setError(null);
    try {
      const res = await apiFetch<{ order: Partial<OrderRecord> & { id: string } }>(
        `/api/admin/orders/${id}`,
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

  const renderPriceEditor = (order: OrderRecord) => {
    if (editingPriceId !== order.id) return null;
    const autoSubtotal = order.items.reduce((sum, item) => {
      const unit = Math.max(0, Math.round(Number(editItemPrices[item.id] ?? '0') || 0));
      return sum + unit * item.quantity;
    }, 0);
    const deliveryVal = Math.max(0, Math.round(Number(editDelivery) || 0));
    const grandTotal = autoSubtotal + deliveryVal;

    return (
      <div className="mt-4 overflow-hidden rounded-xl border border-amber-300 bg-amber-50/50">
        <div className="flex items-center justify-between border-b border-amber-200 bg-amber-50 px-4 py-2.5">
          <span className="text-xs font-extrabold text-amber-900">
            Update Order Price — {order.orderCode}
          </span>
          <span className="text-[11px] font-medium text-amber-800/80">
            Updates this order only (menu price unchanged)
          </span>
        </div>

        <div className="p-4 space-y-3">
          {/* Per-Item Table */}
          <div className="overflow-x-auto rounded-lg border border-amber-200/80 bg-white">
            <table className="w-full text-left text-xs">
              <thead>
                <tr className="border-b border-slate-100 bg-slate-50/70 text-[10.5px] font-bold uppercase tracking-wider text-slate-500">
                  <th className="px-3 py-2">Item</th>
                  <th className="px-3 py-2 text-center">Qty</th>
                  <th className="px-3 py-2">Unit Price (₹)</th>
                  <th className="px-3 py-2 text-right">Total</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {order.items.map((item) => {
                  const unitVal = Math.max(
                    0,
                    Math.round(Number(editItemPrices[item.id] ?? '0') || 0)
                  );
                  const lineTotal = unitVal * item.quantity;
                  return (
                    <tr key={item.id}>
                      <td className="px-3 py-2 font-semibold text-slate-900">
                        {item.itemName}
                      </td>
                      <td className="px-3 py-2 text-center font-semibold text-slate-600">
                        × {item.quantity}
                      </td>
                      <td className="px-3 py-2">
                        <input
                          type="number"
                          min={0}
                          value={editItemPrices[item.id] ?? ''}
                          onChange={(e) =>
                            setEditItemPrices((prev) => ({
                              ...prev,
                              [item.id]: e.target.value,
                            }))
                          }
                          className="w-24 rounded-lg border border-slate-300 bg-white px-2.5 py-1 text-xs font-bold text-slate-900 focus:border-amber-400 focus:outline-none"
                        />
                      </td>
                      <td className="px-3 py-2 text-right font-bold text-slate-900">
                        ₹{lineTotal}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          {/* Summary Totals + Delivery Fee + Actions */}
          <div className="flex flex-col gap-3 rounded-lg border border-amber-200/80 bg-white p-3.5 sm:flex-row sm:items-end sm:justify-between">
            <div className="flex flex-wrap items-end gap-4">
              <div>
                <div className="text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                  Items Subtotal (Auto)
                </div>
                <div className="mt-0.5 text-sm font-extrabold text-slate-900">
                  ₹{autoSubtotal}
                </div>
              </div>
              <div>
                <label className="mb-1 block text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                  Delivery Fee (₹)
                </label>
                <input
                  type="number"
                  min={0}
                  value={editDelivery}
                  onChange={(e) => setEditDelivery(e.target.value)}
                  className="w-28 rounded-lg border border-slate-300 bg-white px-2.5 py-1 text-sm font-bold text-slate-900 focus:border-amber-400 focus:outline-none"
                />
              </div>
              <div>
                <div className="text-[11px] font-semibold uppercase tracking-wide text-amber-700">
                  Grand Total
                </div>
                <div className="mt-0.5 text-lg font-extrabold text-amber-800">
                  ₹{grandTotal}
                </div>
              </div>
            </div>

            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={() => setEditingPriceId(null)}
                className="rounded-lg border border-slate-300 bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-50"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={savingPrice}
                onClick={() => handleSavePrice(order)}
                className="rounded-lg bg-amber-400 px-4 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500 disabled:opacity-60"
              >
                {savingPrice ? 'Saving...' : 'Save Updated Price'}
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  };

  const renderOrderActions = (order: OrderRecord) => {
    const activeAction = busyActionByOrder[order.id];
    const isOrderBusy = Boolean(activeAction);
    const isKey = (suffix: string) => activeAction === suffix;
    return (
    <div className="flex flex-wrap items-center gap-2">
      {['PLACED', 'CONFIRMED', 'PREPARING'].includes(order.status) &&
        editingPriceId !== order.id && (
          <button
            type="button"
            disabled={isOrderBusy}
            onClick={() => openPriceEditor(order)}
            className="inline-flex items-center gap-1 rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-xs font-bold text-amber-900 hover:bg-amber-100 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
          >
            <Pencil className="h-3.5 w-3.5" />
            Edit Price
          </button>
        )}
      {order.status === 'PLACED' && (
        <>
          <button
            type="button"
            disabled={isOrderBusy}
            onClick={() => updateOrder(order.id, { status: 'CONFIRMED' })}
            className="inline-flex items-center gap-1.5 rounded-lg bg-amber-400 px-3.5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
          >
            {isKey('CONFIRMED') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
            {isKey('CONFIRMED') ? 'Confirming...' : 'Confirm Order'}
          </button>
          <button
            type="button"
            disabled={isOrderBusy}
            onClick={() => updateOrder(order.id, { status: 'REJECTED', reason: 'Rejected by admin' })}
            className="inline-flex items-center gap-1.5 rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2 text-xs font-semibold text-rose-700 hover:bg-rose-100 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
          >
            {isKey('REJECTED') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
            {isKey('REJECTED') ? 'Rejecting...' : 'Reject'}
          </button>
        </>
      )}
      {order.status === 'CONFIRMED' && (
        <button
          type="button"
          disabled={isOrderBusy}
          onClick={() => updateOrder(order.id, { status: 'PREPARING' })}
          className="inline-flex items-center gap-1.5 rounded-lg bg-indigo-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-indigo-700 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
        >
          {isKey('PREPARING') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
          {isKey('PREPARING') ? 'Updating...' : 'Mark Preparing'}
        </button>
      )}
      {order.status === 'PREPARING' && (
        <button
          type="button"
          disabled={isOrderBusy}
          onClick={() => updateOrder(order.id, { status: 'READY_FOR_DELIVERY' })}
          className="inline-flex items-center gap-1.5 rounded-lg bg-purple-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-purple-700 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
        >
          {isKey('READY_FOR_DELIVERY') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
          {isKey('READY_FOR_DELIVERY') ? 'Updating...' : 'Ready for Delivery'}
        </button>
      )}
      {order.status === 'READY_FOR_DELIVERY' && (
        <button
          type="button"
          disabled={isOrderBusy}
          onClick={() => updateOrder(order.id, { status: 'OUT_FOR_DELIVERY' })}
          className="inline-flex items-center gap-1.5 rounded-lg bg-cyan-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-cyan-700 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
        >
          {isKey('OUT_FOR_DELIVERY') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
          {isKey('OUT_FOR_DELIVERY') ? 'Updating...' : 'Out for Delivery'}
        </button>
      )}
      {order.status === 'OUT_FOR_DELIVERY' && (
        <button
          type="button"
          disabled={isOrderBusy}
          onClick={() => updateOrder(order.id, { status: 'DELIVERED' })}
          className="inline-flex items-center gap-1.5 rounded-lg bg-emerald-600 px-3.5 py-2 text-xs font-semibold text-white hover:bg-emerald-700 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
        >
          {isKey('DELIVERED') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
          {isKey('DELIVERED') ? 'Updating...' : 'Mark Delivered'}
        </button>
      )}
      {['CONFIRMED', 'PREPARING'].includes(order.status) && (
        <button
          type="button"
          disabled={isOrderBusy}
          onClick={() => updateOrder(order.id, { status: 'CANCELLED', reason: 'Cancelled by admin' })}
          className="inline-flex items-center gap-1.5 rounded-lg border border-slate-300 px-3.5 py-2 text-xs font-medium text-slate-600 hover:bg-slate-100 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
        >
          {isKey('CANCELLED') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
          {isKey('CANCELLED') ? 'Cancelling...' : 'Cancel Order'}
        </button>
      )}
      {order.paymentStatus === 'PENDING' &&
        !['REJECTED', 'CANCELLED'].includes(order.status) && (
          <button
            type="button"
            disabled={isOrderBusy}
            onClick={() => updateOrder(order.id, { paymentStatus: 'COLLECTED' })}
            className="inline-flex items-center gap-1.5 rounded-lg border border-emerald-300 bg-emerald-50 px-3.5 py-2 text-xs font-semibold text-emerald-800 hover:bg-emerald-100 disabled:cursor-not-allowed disabled:opacity-60 sm:py-1.5"
          >
            {isKey('COLLECTED') && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
            {isKey('COLLECTED') ? 'Saving...' : 'Confirm COD Collected'}
          </button>
        )}
    </div>
    );
  };

  const renderShareButtons = (copyKey: string, waMessage: string, waUrl: string) => {
    const isCopied = copiedKey === copyKey;
    return (
      <div className="flex w-full flex-col gap-2 sm:ml-auto sm:w-auto sm:flex-row sm:items-center">
        <button
          type="button"
          onClick={() => handleCopyMessage(copyKey, waMessage)}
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
    );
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
            onChange={(e) => {
              setLoading(true);
              setBranchFilter(e.target.value);
            }}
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
            onChange={(e) => {
              setLoading(true);
              setStatusFilter(e.target.value);
            }}
            className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm sm:w-auto"
          >
            <option value="">All Statuses</option>
            <option value="PLACED">Pending Confirmation</option>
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
            onChange={(e) => {
              setLoading(true);
              setDateFilter(e.target.value);
            }}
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
        {loading &&
          Array.from({ length: 3 }).map((_, idx) => (
            <OrderCardSkeleton key={idx} />
          ))}

        {!loading && groupedCards.map((group) => {
          const isMulti = group.orders.length > 1 && group.groupCode !== null;

          if (isMulti) {
            const first = group.orders[0];
            const firstParsed = parseDeliveryInstructions(
              first.deliveryInstructions
            );
            const grandTotal = group.orders.reduce((sum, o) => sum + o.totalAmount, 0);
            const groupedPayload = {
              groupCode: group.groupCode!,
              customerName: first.customer.name,
              contactPhone: first.contactPhone,
              deliveryAddress: first.deliveryAddress,
              deliveryInstructions: first.deliveryInstructions,
              orders: group.orders.map((o) => ({
                orderCode: o.orderCode,
                branchName: o.branch.name,
                subtotal: o.subtotal,
                deliveryCharge: o.deliveryCharge,
                totalAmount: o.totalAmount,
                items: o.items,
              })),
            };
            const waMessage = formatGroupedWhatsAppMessage(groupedPayload);
            const waUrl = formatGroupedWhatsAppShareUrl(groupedPayload);

            return (
              <div
                key={group.key}
                className="rounded-xl border border-amber-200 bg-white p-4 shadow-2xs sm:p-5"
              >
                {/* Shared Group Header */}
                <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="inline-flex items-center gap-1 rounded-md bg-amber-100 px-2 py-0.5 text-xs font-bold text-amber-800">
                        <Layers className="h-3.5 w-3.5" />
                        {group.groupCode}
                      </span>
                      <span className="rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-semibold text-slate-700">
                        {group.orders.length} Hotels Combined
                      </span>
                      {firstParsed.payMode && (
                        <span className="rounded-full border border-indigo-200 bg-indigo-50 px-2.5 py-0.5 text-xs font-semibold text-indigo-700">
                          {firstParsed.payMode}
                        </span>
                      )}
                    </div>
                    <div className="mt-1.5 text-sm text-slate-700">
                      <span className="font-semibold text-slate-900">{first.customer.name}</span> (
                      {first.contactPhone})
                    </div>
                    <div className="mt-0.5 flex flex-wrap items-center gap-2 text-xs text-slate-500">
                      <span>
                        Address: {first.deliveryAddress}
                        {firstParsed.cleanNotes ? ` · Note: ${firstParsed.cleanNotes}` : ''}
                      </span>
                      {firstParsed.mapPin && (
                        <a
                          href={firstParsed.mapPin}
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
                    <div className="text-lg font-extrabold text-slate-900">₹{grandTotal}</div>
                    <div className="text-xs text-slate-400">
                      {new Date(first.placedAt).toLocaleString('en-IN')}
                    </div>
                  </div>
                </div>

                {/* Per-Hotel Sections Inside the Same Card */}
                <div className="mt-4 space-y-3 border-t border-slate-100 pt-4">
                  {group.orders.map((order) => (
                    <div
                      key={order.id}
                      className="rounded-xl border border-slate-200 bg-slate-50/60 p-3.5"
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="text-sm font-bold text-slate-900">
                            {order.branch.name}
                          </span>
                          <span className="text-xs font-semibold text-slate-500">
                            {order.orderCode}
                          </span>
                          <StatusBadge status={order.status} />
                          <StatusBadge status={order.paymentStatus} />
                        </div>
                        <span className="text-sm font-extrabold text-slate-900">
                          ₹{order.totalAmount}
                        </span>
                      </div>

                      <div className="mt-2.5 flex flex-wrap gap-2 text-xs text-slate-700">
                        {order.items.map((item) => {
                          const imgUrl =
                            item.menuItem?.imageUrl &&
                            !item.menuItem.imageUrl.includes('default_image.png')
                              ? item.menuItem.imageUrl
                              : null;
                          return (
                            <span
                              key={item.id}
                              className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white py-1 pr-2.5 pl-1 font-medium"
                            >
                              {imgUrl ? (
                                // eslint-disable-next-line @next/next/no-img-element
                                <img
                                  src={imgUrl}
                                  alt={item.itemName}
                                  loading="lazy"
                                  className="h-8 w-8 rounded-md object-cover"
                                />
                              ) : (
                                <span className="flex h-8 w-8 items-center justify-center rounded-md bg-slate-100 text-slate-400">
                                  <UtensilsCrossed className="h-3.5 w-3.5" />
                                </span>
                              )}
                              <span>
                                {item.itemName} × {item.quantity}{' '}
                                <span className="font-semibold text-slate-900">
                                  (₹{item.lineTotal})
                                </span>
                              </span>
                            </span>
                          );
                        })}
                      </div>

                      <div className="mt-3">{renderOrderActions(order)}</div>
                      {renderPriceEditor(order)}
                    </div>
                  ))}
                </div>

                {/* Combined Copy + WhatsApp Bar */}
                <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 pt-3.5">
                  <span className="text-xs font-medium text-slate-500">
                    Share all {group.orders.length} hotels together for the rider
                  </span>
                  {renderShareButtons(group.key, waMessage, waUrl)}
                </div>
              </div>
            );
          }

          // Single-Hotel Order Card
          const order = group.orders[0];
          const parsedNotes = parseDeliveryInstructions(
            order.deliveryInstructions
          );
          const waPayload = {
            orderCode: order.orderCode,
            branchName: order.branch.name,
            customerName: order.customer.name,
            contactPhone: order.contactPhone,
            deliveryAddress: order.deliveryAddress,
            deliveryInstructions: order.deliveryInstructions,
            subtotal: order.subtotal,
            deliveryCharge: order.deliveryCharge,
            totalAmount: order.totalAmount,
            items: order.items,
          };
          const waMessage = formatWhatsAppMessage(waPayload);
          const waUrl = formatWhatsAppShareUrl(waPayload);

          return (
            <div
              key={order.id}
              className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5"
            >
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
                  <div className="mt-1 text-sm text-slate-600">
                    <span className="font-semibold text-slate-800">{order.branch.name}</span> ·{' '}
                    {order.customer.name} ({order.contactPhone})
                  </div>
                  <div className="mt-0.5 flex flex-wrap items-center gap-2 text-xs text-slate-500">
                    <span>
                      Address: {order.deliveryAddress}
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
                {order.items.map((item) => {
                  const imgUrl =
                    item.menuItem?.imageUrl &&
                    !item.menuItem.imageUrl.includes('default_image.png')
                      ? item.menuItem.imageUrl
                      : null;
                  return (
                    <span
                      key={item.id}
                      className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-slate-50 py-1 pr-2.5 pl-1 font-medium"
                    >
                      {imgUrl ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          src={imgUrl}
                          alt={item.itemName}
                          loading="lazy"
                          className="h-8 w-8 rounded-md object-cover"
                        />
                      ) : (
                        <span className="flex h-8 w-8 items-center justify-center rounded-md bg-white text-slate-400">
                          <UtensilsCrossed className="h-3.5 w-3.5" />
                        </span>
                      )}
                      <span>
                        {item.itemName} × {item.quantity}{' '}
                        <span className="font-semibold text-slate-900">
                          (₹{item.lineTotal})
                        </span>
                      </span>
                    </span>
                  );
                })}
              </div>

              <div className="mt-4 flex flex-wrap items-center gap-2">
                {renderOrderActions(order)}
                {renderShareButtons(order.id, waMessage, waUrl)}
              </div>
              {renderPriceEditor(order)}
            </div>
          );
        })}

        {!loading && orders.length === 0 && (
          <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-400">
            No orders match your current filters.
          </div>
        )}
      </div>
    </div>
  );
}
