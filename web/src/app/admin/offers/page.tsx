'use client';

import React, { useEffect, useState } from 'react';
import { Eye, EyeOff, Loader2, Plus, Tag, Trash2, X } from 'lucide-react';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

interface OfferBanner {
  id: string;
  title: string;
  imageUrl: string;
  targetBranchId: string | null;
  targetBranch: { id: string; name: string } | null;
  sortOrder: number;
  isActive: boolean;
}

export default function MainAdminOffersPage() {
  const [banners, setBanners] = useState<OfferBanner[]>([]);
  const [branches, setBranches] = useState<{ id: string; name: string }[]>([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);

  const [title, setTitle] = useState('');
  const [imageUrl, setImageUrl] = useState('');
  const [targetBranchId, setTargetBranchId] = useState('');
  const [sortOrder, setSortOrder] = useState('0');
  const [isActive, setIsActive] = useState(true);
  const [saving, setSaving] = useState(false);
  const [busyBannerKey, setBusyBannerKey] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const loadData = async () => {
    const [oRes, bRes] = await Promise.all([
      apiFetch<{ banners: OfferBanner[] }>('/api/admin/banners'),
      apiFetch<{ branches: { id: string; name: string }[] }>('/api/admin/branches'),
    ]);
    setBanners(oRes.banners);
    setBranches(bRes.branches);
  };

  useEffect(() => {
    let active = true;
    Promise.all([
      apiFetch<{ banners: OfferBanner[] }>('/api/admin/banners'),
      apiFetch<{ branches: { id: string; name: string }[] }>('/api/admin/branches'),
    ])
      .then(([oRes, bRes]) => {
        if (!active) return;
        setBanners(oRes.banners);
        setBranches(bRes.branches);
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
  }, []);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (!title.trim() || !imageUrl.trim()) {
      setError('Please enter a title and upload an offer banner image.');
      return;
    }

    setSaving(true);
    try {
      await apiFetch('/api/admin/banners', {
        method: 'POST',
        body: JSON.stringify({
          title: title.trim(),
          imageUrl: imageUrl.trim(),
          targetBranchId: targetBranchId || null,
          sortOrder: Number(sortOrder) || 0,
          isActive,
        }),
      });
      setTitle('');
      setImageUrl('');
      setTargetBranchId('');
      setSortOrder('0');
      setIsActive(true);
      setShowForm(false);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to create offer');
    } finally {
      setSaving(false);
    }
  };

  const toggleActive = async (banner: OfferBanner) => {
    const key = `${banner.id}:toggle`;
    if (busyBannerKey) return;
    setBusyBannerKey(key);
    setError(null);
    try {
      await apiFetch('/api/admin/banners', {
        method: 'PATCH',
        body: JSON.stringify({ id: banner.id, isActive: !banner.isActive }),
      });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to update offer');
    } finally {
      setBusyBannerKey(null);
    }
  };

  const handleDelete = async (id: string) => {
    if (!confirm('Delete this offer banner?')) return;
    const key = `${id}:delete`;
    if (busyBannerKey) return;
    setBusyBannerKey(key);
    setError(null);
    try {
      await apiFetch(`/api/admin/banners?id=${encodeURIComponent(id)}`, {
        method: 'DELETE',
      });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete offer');
    } finally {
      setBusyBannerKey(null);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900">
            Offers For You (Banners)
          </h1>
          <p className="mt-0.5 text-sm text-slate-500">
            Control the offer carousel displayed on the mobile app Home screen.
          </p>
        </div>
        <button
          type="button"
          onClick={() => setShowForm((v) => !v)}
          className="inline-flex items-center gap-1.5 rounded-xl bg-amber-400 px-4 py-2.5 text-sm font-bold text-slate-950 shadow-2xs hover:bg-amber-500"
        >
          {showForm ? <X className="h-4 w-4" /> : <Plus className="h-4 w-4" />}
          {showForm ? 'Close Form' : 'Add Offer Banner'}
        </button>
      </div>

      {error && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-700">
          {error}
        </div>
      )}

      {showForm && (
        <form
          onSubmit={handleCreate}
          className="space-y-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm"
        >
          <h2 className="text-base font-bold text-slate-900">New Offer Banner</h2>
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">
                Offer Title *
              </label>
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g. Flat 50% Off — Use SQUAD50"
                className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm outline-none focus:border-amber-400"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">
                Link to Restaurant (Optional)
              </label>
              <select
                value={targetBranchId}
                onChange={(e) => setTargetBranchId(e.target.value)}
                className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm outline-none focus:border-amber-400"
              >
                <option value="">No link (Display only)</option>
                {branches.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.name}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">
                Sort Order (0 shows first)
              </label>
              <input
                type="number"
                value={sortOrder}
                onChange={(e) => setSortOrder(e.target.value)}
                className="w-full rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm outline-none focus:border-amber-400"
              />
            </div>
            <div className="flex items-end pb-2">
              <label className="inline-flex cursor-pointer items-center gap-2 text-sm font-medium text-slate-700">
                <input
                  type="checkbox"
                  checked={isActive}
                  onChange={(e) => setIsActive(e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-amber-500"
                />
                Show immediately on mobile app
              </label>
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-600">
              Banner Image (Recommended 16:7 · 1200 × 525 px) *
            </label>
            <ImageUploader
              value={imageUrl}
              onChange={setImageUrl}
              folder="eatsquad/offers"
            />
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={() => setShowForm(false)}
              className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={saving}
              className="rounded-xl bg-amber-400 px-5 py-2 text-sm font-bold text-slate-950 hover:bg-amber-500 disabled:opacity-60"
            >
              {saving ? 'Saving...' : 'Publish Offer'}
            </button>
          </div>
        </form>
      )}

      {loading ? (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
          {Array.from({ length: 2 }).map((_, idx) => (
            <div
              key={idx}
              className="animate-pulse overflow-hidden rounded-2xl border border-slate-200 bg-white"
            >
              <div className="h-40 w-full bg-slate-200" />
              <div className="space-y-2 p-4">
                <div className="h-4 w-48 rounded bg-slate-200" />
                <div className="h-3 w-32 rounded bg-slate-100" />
              </div>
            </div>
          ))}
        </div>
      ) : banners.length === 0 ? (
        <div className="rounded-2xl border border-slate-200 bg-white py-16 text-center shadow-2xs">
          <Tag className="mx-auto mb-3 h-10 w-10 text-slate-300" />
          <p className="font-semibold text-slate-700">No offer banners yet</p>
          <p className="mt-1 text-xs text-slate-400">
            Click &ldquo;Add Offer Banner&rdquo; above to show offers on the app Home screen.
          </p>
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
          {banners.map((banner) => (
            <div
              key={banner.id}
              className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs"
            >
              <div className="relative h-44 w-full bg-slate-100">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={banner.imageUrl}
                  alt={banner.title}
                  className={`h-full w-full object-cover ${banner.isActive ? '' : 'grayscale opacity-60'}`}
                />
                <span
                  className={`absolute top-3 left-3 rounded-full px-2.5 py-0.5 text-xs font-bold ${
                    banner.isActive
                      ? 'bg-emerald-500 text-white'
                      : 'bg-slate-700 text-white'
                  }`}
                >
                  {banner.isActive ? 'Active on App' : 'Hidden'}
                </span>
              </div>
              <div className="flex items-start justify-between gap-3 p-4">
                <div className="min-w-0">
                  <div className="truncate font-bold text-slate-900">
                    {banner.title}
                  </div>
                  <div className="mt-0.5 text-xs text-slate-500">
                    Order: {banner.sortOrder}
                    {banner.targetBranch
                      ? ` · Links to ${banner.targetBranch.name}`
                      : ' · Display only'}
                  </div>
                </div>
                <div className="flex shrink-0 items-center gap-1.5">
                  <button
                    type="button"
                    disabled={busyBannerKey?.startsWith(`${banner.id}:`) ?? false}
                    onClick={() => toggleActive(banner)}
                    className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-slate-50 px-2.5 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-100 disabled:cursor-not-allowed disabled:opacity-60"
                  >
                    {busyBannerKey === `${banner.id}:toggle` ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : banner.isActive ? (
                      <EyeOff className="h-3.5 w-3.5" />
                    ) : (
                      <Eye className="h-3.5 w-3.5" />
                    )}
                    {busyBannerKey === `${banner.id}:toggle`
                      ? 'Saving...'
                      : banner.isActive
                        ? 'Hide'
                        : 'Show'}
                  </button>
                  <button
                    type="button"
                    disabled={busyBannerKey?.startsWith(`${banner.id}:`) ?? false}
                    onClick={() => handleDelete(banner.id)}
                    className="rounded-lg border border-rose-200 bg-rose-50 p-1.5 text-rose-600 hover:bg-rose-100 disabled:cursor-not-allowed disabled:opacity-60"
                    title="Delete banner"
                  >
                    {busyBannerKey === `${banner.id}:delete` ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : (
                      <Trash2 className="h-3.5 w-3.5" />
                    )}
                  </button>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
