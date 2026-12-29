'use client';

import React, { useEffect, useState } from 'react';
import {
  Plus,
  Pencil,
  Trash2,
  MapPin,
  Store,
  UserPlus,
  KeyRound,
  X,
  Phone,
  Clock,
  Navigation,
  Loader2,
  ArrowLeft,
} from 'lucide-react';
import { PasswordInput } from '@/components/PasswordInput';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

interface TimingSlot {
  open: string;
  close: string;
}

const WEEKDAY_OPTIONS = [
  { key: 'SUN', label: 'Sun' },
  { key: 'MON', label: 'Mon' },
  { key: 'TUE', label: 'Tue' },
  { key: 'WED', label: 'Wed' },
  { key: 'THU', label: 'Thu' },
  { key: 'FRI', label: 'Fri' },
  { key: 'SAT', label: 'Sat' },
] as const;

interface Branch {
  id: string;
  cityId: string;
  name: string;
  description: string | null;
  imageUrl: string | null;
  address: string;
  phone: string;
  whatsappNumber: string | null;
  mapsUrl: string | null;
  latitude: number | null;
  longitude: number | null;
  deliveryRadiusKm: number;
  perKmCharge: number;
  openingHours: TimingSlot[] | null;
  closedDays: string[] | null;
  isServiceActive: boolean;
  isOpen: boolean;
  overrideMode?: 'AUTO' | 'FORCE_OPEN' | 'FORCE_CLOSED';
  isDelayed?: boolean;
  isStarRated?: boolean;
  isPureVeg?: boolean;
  isSeafood?: boolean;
  isSweets?: boolean;
  city: { id: string; name: string };
  admins: { id: string; name: string; email: string; isActive: boolean }[];
}

function formatTime12h(time24: string): string {
  const parts = time24.split(':');
  if (parts.length < 2) return time24;
  const h = Number(parts[0]);
  const m = Number(parts[1]);
  if (!Number.isFinite(h) || !Number.isFinite(m)) return time24;
  const period = h >= 12 ? 'PM' : 'AM';
  const hour12 = h % 12 === 0 ? 12 : h % 12;
  return `${hour12}:${String(m).padStart(2, '0')} ${period}`;
}

export default function MainAdminBranchesPage() {
  const [branches, setBranches] = useState<Branch[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  // Unified Add / Edit Location Modal
  const [showLocationModal, setShowLocationModal] = useState(false);
  const [editingBranch, setEditingBranch] = useState<Branch | null>(null);

  // Section 1: Location, Radius & Delivery Fee
  const [cityName, setCityName] = useState('');
  const [deliveryRadiusKm, setDeliveryRadiusKm] = useState('5');
  const [perKmCharge, setPerKmCharge] = useState('15');
  const [mapsUrl, setMapsUrl] = useState('');
  const [latitude, setLatitude] = useState('');
  const [longitude, setLongitude] = useState('');
  const [extractingMap, setExtractingMap] = useState(false);

  // Section 2: Restaurant Details & Timings
  const [branchName, setBranchName] = useState('');
  const [branchPhone, setBranchPhone] = useState('');
  const [branchDesc, setBranchDesc] = useState('');
  const [branchAddress, setBranchAddress] = useState('');
  const [branchWhatsapp, setBranchWhatsapp] = useState('');
  const [branchImageUrl, setBranchImageUrl] = useState('');
  const [branchIsOpen, setBranchIsOpen] = useState(true);
  const [timings, setTimings] = useState<TimingSlot[]>([
    { open: '11:00', close: '22:30' },
  ]);
  const [closedDays, setClosedDays] = useState<string[]>([]);

  // Section 3: Branch Admin Login (on create)
  const [createLoginNow, setCreateLoginNow] = useState(true);
  const [accountName, setAccountName] = useState('');
  const [accountEmail, setAccountEmail] = useState('');
  const [accountPassword, setAccountPassword] = useState('');

  // Standalone Add Login Modal (for existing branches)
  const [showAccountModal, setShowAccountModal] = useState(false);
  const [accountBranchId, setAccountBranchId] = useState('');

  // Change Branch Password Modal
  const [resetTarget, setResetTarget] = useState<{
    branchId: string;
    userId: string;
    email: string;
  } | null>(null);
  const [resetPasswordValue, setResetPasswordValue] = useState('');

  const [saving, setSaving] = useState(false);
  const [busyBranchKey, setBusyBranchKey] = useState<string | null>(null);

  const loadData = async () => {
    const bRes = await apiFetch<{ branches: Branch[] }>('/api/admin/branches');
    setBranches(bRes.branches);
  };

  useEffect(() => {
    let active = true;
    apiFetch<{ branches: Branch[] }>('/api/admin/branches')
      .then((bRes) => {
        if (active) setBranches(bRes.branches);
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

  const flashSuccess = (msg: string) => {
    setSuccessMsg(msg);
    setTimeout(() => setSuccessMsg(null), 4000);
  };

  const openAddLocation = () => {
    setEditingBranch(null);
    setError(null);
    setCityName('');
    setDeliveryRadiusKm('5');
    setPerKmCharge('15');
    setMapsUrl('');
    setLatitude('');
    setLongitude('');
    setBranchName('');
    setBranchPhone('');
    setBranchDesc('');
    setBranchAddress('');
    setBranchWhatsapp('');
    setBranchImageUrl('');
    setBranchIsOpen(true);
    setTimings([{ open: '11:00', close: '22:30' }]);
    setClosedDays([]);
    setCreateLoginNow(true);
    setAccountName('');
    setAccountEmail('');
    setAccountPassword('');
    setShowLocationModal(true);
  };

  const openEditLocation = (branch: Branch) => {
    setEditingBranch(branch);
    setError(null);
    setCityName(branch.city?.name ?? '');
    setDeliveryRadiusKm(String(branch.deliveryRadiusKm ?? 5));
    setPerKmCharge(String(branch.perKmCharge ?? 15));
    setMapsUrl(branch.mapsUrl ?? '');
    setLatitude(branch.latitude !== null ? String(branch.latitude) : '');
    setLongitude(branch.longitude !== null ? String(branch.longitude) : '');
    setBranchName(branch.name);
    setBranchPhone(branch.phone);
    setBranchDesc(branch.description ?? '');
    setBranchAddress(branch.address);
    setBranchWhatsapp(branch.whatsappNumber ?? '');
    setBranchImageUrl(branch.imageUrl ?? '');
    setBranchIsOpen(branch.isOpen);
    setTimings(
      Array.isArray(branch.openingHours) && branch.openingHours.length > 0
        ? branch.openingHours
        : [{ open: '11:00', close: '22:30' }]
    );
    setClosedDays(
      Array.isArray(branch.closedDays) ? branch.closedDays : []
    );
    setCreateLoginNow(false);
    setShowLocationModal(true);
  };

  const handleExtractCoords = async (urlOverride?: string) => {
    const raw = (urlOverride ?? mapsUrl).trim();
    if (!raw) return;
    setExtractingMap(true);
    setError(null);
    try {
      const res = await apiFetch<{
        latitude: number;
        longitude: number;
        resolvedUrl?: string;
      }>('/api/admin/maps/resolve', {
        method: 'POST',
        body: JSON.stringify({ url: raw }),
      });
      setLatitude(res.latitude.toFixed(6));
      setLongitude(res.longitude.toFixed(6));
      flashSuccess('Location coordinates extracted from Google Maps.');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not extract coordinates');
    } finally {
      setExtractingMap(false);
    }
  };

  const addTimingSlot = () => {
    setTimings((prev) => [...prev, { open: '18:00', close: '22:30' }]);
  };

  const updateTimingSlot = (
    idx: number,
    field: 'open' | 'close',
    value: string
  ) => {
    setTimings((prev) =>
      prev.map((slot, i) => (i === idx ? { ...slot, [field]: value } : slot))
    );
  };

  const removeTimingSlot = (idx: number) => {
    setTimings((prev) =>
      prev.length <= 1 ? prev : prev.filter((_, i) => i !== idx)
    );
  };

  const toggleClosedDay = (dayKey: string) => {
    setClosedDays((prev) =>
      prev.includes(dayKey)
        ? prev.filter((d) => d !== dayKey)
        : [...prev, dayKey]
    );
  };

  const handleSaveLocation = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError(null);

    try {
      const parsedLat = latitude.trim() ? Number(latitude.trim()) : null;
      const parsedLng = longitude.trim() ? Number(longitude.trim()) : null;
      const parsedRadius = Number(deliveryRadiusKm);
      const parsedPerKm = Number(perKmCharge);

      if (!Number.isFinite(parsedRadius) || parsedRadius < 0.5) {
        throw new Error('Delivery radius must be at least 0.5 km.');
      }
      if (!Number.isFinite(parsedPerKm) || parsedPerKm < 0) {
        throw new Error('Delivery charge per km must be 0 or greater.');
      }
      if (
        (parsedLat !== null && !Number.isFinite(parsedLat)) ||
        (parsedLng !== null && !Number.isFinite(parsedLng))
      ) {
        throw new Error('Latitude and Longitude must be valid numbers.');
      }

      const validTimings = timings.filter(
        (s) => s.open.trim() !== '' && s.close.trim() !== ''
      );

      const payload = {
        cityName: cityName.trim(),
        name: branchName.trim(),
        description: branchDesc.trim() || null,
        address: branchAddress.trim(),
        phone: branchPhone.trim(),
        whatsappNumber: branchWhatsapp.trim() || null,
        imageUrl: branchImageUrl.trim() || null,
        mapsUrl: mapsUrl.trim() || null,
        latitude: parsedLat,
        longitude: parsedLng,
        deliveryRadiusKm: parsedRadius,
        perKmCharge: Math.round(parsedPerKm),
        openingHours: validTimings,
        closedDays,
        isOpen: branchIsOpen,
      };

      if (editingBranch) {
        await apiFetch(`/api/admin/branches/${editingBranch.id}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
        flashSuccess('Location & shop details updated.');
      } else {
        const res = await apiFetch<{ branch: Branch }>('/api/admin/branches', {
          method: 'POST',
          body: JSON.stringify(payload),
        });

        if (createLoginNow) {
          await apiFetch(`/api/admin/branches/${res.branch.id}/accounts`, {
            method: 'POST',
            body: JSON.stringify({
              name: accountName.trim(),
              email: accountEmail.trim(),
              password: accountPassword,
            }),
          });
        }
        flashSuccess('Location, shop timings, and branch created!');
      }

      setShowLocationModal(false);
      await loadData();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to save location');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteBranch = async (branch: Branch) => {
    if (
      !confirm(
        `Delete "${branch.name}" and its branch login accounts? (Branches with historical orders cannot be deleted.)`
      )
    ) {
      return;
    }
    try {
      await apiFetch(`/api/admin/branches/${branch.id}`, { method: 'DELETE' });
      flashSuccess('Location deleted.');
      await loadData();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Delete failed');
    }
  };

  const toggleBranchService = async (branch: Branch) => {
    const key = `${branch.id}:service`;
    if (busyBranchKey) return;
    setBusyBranchKey(key);
    try {
      await apiFetch(`/api/admin/branches/${branch.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ isServiceActive: !branch.isServiceActive }),
      });
      await loadData();
    } finally {
      setBusyBranchKey(null);
    }
  };

  const setBranchOverrideMode = async (
    branch: Branch,
    overrideMode: 'AUTO' | 'FORCE_OPEN' | 'FORCE_CLOSED'
  ) => {
    const key = `${branch.id}:${overrideMode}`;
    if (busyBranchKey) return;
    setBusyBranchKey(key);
    setError(null);
    try {
      await apiFetch(`/api/admin/branches/${branch.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ overrideMode }),
      });
      await loadData();
      flashSuccess(
        overrideMode === 'FORCE_OPEN'
          ? `${branch.name} is now Open Now.`
          : overrideMode === 'FORCE_CLOSED'
            ? `${branch.name} is now Closed Now.`
            : `${branch.name} is now Following Hours.`
      );
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to update branch status');
    } finally {
      setBusyBranchKey(null);
    }
  };

  const toggleBranchBadge = async (
    branch: Branch,
    field: 'isStarRated' | 'isPureVeg' | 'isSeafood' | 'isSweets' | 'isDelayed'
  ) => {
    const key = `${branch.id}:${field}`;
    if (busyBranchKey) return;
    setBusyBranchKey(key);
    setError(null);
    const nextValue = !branch[field];
    try {
      await apiFetch(`/api/admin/branches/${branch.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ [field]: nextValue }),
      });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to update restaurant tag');
    } finally {
      setBusyBranchKey(null);
    }
  };

  const openAddAccountForBranch = (branchId: string) => {
    setAccountBranchId(branchId);
    setAccountName('');
    setAccountEmail('');
    setAccountPassword('');
    setError(null);
    setShowAccountModal(true);
  };

  const handleCreateAccount = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      await apiFetch(`/api/admin/branches/${accountBranchId}/accounts`, {
        method: 'POST',
        body: JSON.stringify({
          name: accountName,
          email: accountEmail,
          password: accountPassword,
        }),
      });
      setShowAccountModal(false);
      flashSuccess('Branch login account created.');
      await loadData();
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Failed to create branch login'
      );
    } finally {
      setSaving(false);
    }
  };

  const toggleAccountActive = async (
    branchId: string,
    userId: string,
    currentActive: boolean
  ) => {
    await apiFetch(`/api/admin/branches/${branchId}/accounts`, {
      method: 'PATCH',
      body: JSON.stringify({ userId, isActive: !currentActive }),
    });
    await loadData();
  };

  const handleDeleteAccount = async (
    branchId: string,
    userId: string,
    email: string
  ) => {
    if (!confirm(`Remove branch login "${email}"?`)) return;
    try {
      await apiFetch(
        `/api/admin/branches/${branchId}/accounts?userId=${userId}`,
        { method: 'DELETE' }
      );
      flashSuccess('Branch login removed.');
      await loadData();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to remove login');
    }
  };

  const handleResetPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!resetTarget) return;
    setSaving(true);
    setError(null);
    try {
      await apiFetch(`/api/admin/branches/${resetTarget.branchId}/accounts`, {
        method: 'PATCH',
        body: JSON.stringify({
          userId: resetTarget.userId,
          newPassword: resetPasswordValue,
        }),
      });
      setResetTarget(null);
      setResetPasswordValue('');
      flashSuccess('Branch password updated.');
    } catch (err) {
      setError(
        err instanceof Error ? err.message : 'Failed to update password'
      );
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6">
      {!showLocationModal && (
        <>
          {/* Header with Single Unified Action */}
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div>
              <h1 className="text-2xl font-bold text-slate-900">
                Locations &amp; Restaurant Branches
              </h1>
              <p className="text-sm text-slate-500">
                Set Google Maps coordinates, delivery radius, per-km fee, shop
                timings, and branch logins in one place.
              </p>
            </div>
            <button
              onClick={openAddLocation}
              className="inline-flex items-center gap-2 rounded-xl bg-amber-400 px-5 py-2.5 text-sm font-bold text-slate-900 shadow-sm hover:bg-amber-300"
            >
              <Plus className="h-4 w-4" /> Add Location
            </button>
          </div>
        </>
      )}

      {error && (
        <div className="flex items-center justify-between rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
          <span>{error}</span>
          <button
            onClick={() => setError(null)}
            className="text-red-500 hover:text-red-700"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      )}
      {successMsg && (
        <div className="rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-700">
          {successMsg}
        </div>
      )}

      {/* Branches Grid */}
      {!showLocationModal && (
        <div className="space-y-4">
        {loading ? (
          Array.from({ length: 3 }).map((_, idx) => (
            <div
              key={idx}
              className="animate-pulse rounded-2xl border border-slate-200 bg-white p-5 shadow-sm"
            >
              <div className="flex flex-wrap items-start justify-between gap-4">
                <div className="flex items-start gap-4">
                  <div className="h-16 w-16 shrink-0 rounded-xl bg-slate-200" />
                  <div className="space-y-2.5">
                    <div className="flex flex-wrap items-center gap-2">
                      <div className="h-5 w-40 rounded-md bg-slate-200" />
                      <div className="h-5 w-16 rounded-full bg-slate-100" />
                      <div className="h-5 w-14 rounded-full bg-slate-100" />
                      <div className="h-5 w-28 rounded-full bg-slate-100" />
                    </div>
                    <div className="h-3.5 w-32 rounded bg-slate-100" />
                    <div className="flex flex-wrap items-center gap-3">
                      <div className="h-3.5 w-28 rounded bg-slate-100" />
                      <div className="h-3.5 w-24 rounded bg-slate-100" />
                      <div className="h-3.5 w-32 rounded bg-slate-100" />
                    </div>
                    <div className="flex items-center gap-2 pt-0.5">
                      <div className="h-6 w-32 rounded-lg bg-slate-100" />
                      <div className="h-6 w-32 rounded-lg bg-slate-100" />
                    </div>
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <div className="h-8 w-24 rounded-lg bg-slate-100" />
                  <div className="h-8 w-16 rounded-lg bg-slate-100" />
                  <div className="h-8 w-24 rounded-lg bg-slate-100" />
                  <div className="h-8 w-16 rounded-lg bg-slate-100" />
                </div>
              </div>
              <div className="mt-4 border-t border-slate-100 pt-3">
                <div className="h-3 w-36 rounded bg-slate-100" />
                <div className="mt-2 h-3 w-64 rounded bg-slate-100" />
              </div>
            </div>
          ))
        ) : branches.length === 0 ? (
          <div className="rounded-2xl border border-slate-200 bg-white py-16 text-center shadow-sm">
            <Store className="mx-auto mb-3 h-10 w-10 text-slate-300" />
            <p className="font-semibold text-slate-700">
              No restaurant locations added yet
            </p>
            <p className="mt-1 text-xs text-slate-400">
              Click &ldquo;+ Add Location&rdquo; above to add your first shop with
              Google Maps coordinates, radius, and timings.
            </p>
          </div>
        ) : (
          branches.map((branch) => (
            <div
              key={branch.id}
              className="rounded-2xl border border-slate-200 bg-white p-5 shadow-2xs transition hover:border-slate-300 sm:p-6"
            >
              {/* Top Row: Shop Logo + Details */}
              <div className="flex flex-col gap-4 sm:flex-row sm:items-start">
                {branch.imageUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    src={branch.imageUrl}
                    alt={branch.name}
                    className="h-20 w-20 shrink-0 rounded-2xl border border-slate-200 bg-slate-50 object-cover"
                  />
                ) : (
                  <div className="flex h-20 w-20 shrink-0 items-center justify-center rounded-2xl border border-amber-100 bg-amber-50 text-amber-600">
                    <Store className="h-8 w-8" />
                  </div>
                )}

                <div className="min-w-0 flex-1 space-y-2.5">
                  <div className="flex flex-wrap items-center gap-2">
                    <h3 className="text-lg font-extrabold tracking-tight text-slate-900">
                      {branch.name}
                    </h3>
                    <span className="rounded-full border border-slate-200 bg-slate-100 px-2.5 py-0.5 text-xs font-semibold text-slate-700">
                      {branch.city?.name}
                    </span>
                    <span
                      className={`rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                        (branch.overrideMode ?? 'AUTO') === 'FORCE_OPEN'
                          ? 'border border-emerald-200 bg-emerald-50 text-emerald-700'
                          : (branch.overrideMode ?? 'AUTO') === 'FORCE_CLOSED'
                            ? 'border border-rose-200 bg-rose-50 text-rose-700'
                            : 'border border-sky-200 bg-sky-50 text-sky-700'
                      }`}
                    >
                      {(branch.overrideMode ?? 'AUTO') === 'FORCE_OPEN'
                        ? 'Open Now'
                        : (branch.overrideMode ?? 'AUTO') === 'FORCE_CLOSED'
                          ? 'Closed Now'
                          : 'Following Hours'}
                    </span>
                    <span className="rounded-full border border-amber-200 bg-amber-50 px-2.5 py-0.5 text-xs font-semibold text-amber-800">
                      {branch.deliveryRadiusKm} km radius · ₹{branch.perKmCharge}/km
                    </span>
                  </div>

                  {branch.description && (
                    <p className="text-sm text-slate-600">
                      {branch.description}
                    </p>
                  )}

                  <div className="flex flex-wrap items-center gap-x-5 gap-y-1.5 text-xs text-slate-500">
                    <span className="inline-flex items-center gap-1.5">
                      <MapPin className="h-3.5 w-3.5 shrink-0 text-slate-400" />
                      {branch.address}
                    </span>
                    <span className="inline-flex items-center gap-1.5">
                      <Phone className="h-3.5 w-3.5 shrink-0 text-slate-400" />
                      {branch.phone}
                    </span>
                    {branch.latitude !== null && branch.longitude !== null && (
                      <span className="inline-flex items-center gap-1.5 font-mono text-slate-500">
                        <Navigation className="h-3.5 w-3.5 shrink-0 text-amber-600" />
                        {branch.latitude.toFixed(5)}, {branch.longitude.toFixed(5)}
                      </span>
                    )}
                  </div>

                  {Array.isArray(branch.openingHours) &&
                    branch.openingHours.length > 0 && (
                      <div className="flex flex-wrap items-center gap-2 pt-0.5">
                        <Clock className="h-3.5 w-3.5 shrink-0 text-amber-600" />
                        {branch.openingHours.map((slot, i) => (
                          <span
                            key={i}
                            className="rounded-lg border border-slate-200 bg-slate-50 px-2.5 py-1 text-xs font-semibold text-slate-700"
                          >
                            {formatTime12h(slot.open)} – {formatTime12h(slot.close)}
                          </span>
                        ))}
                        {Array.isArray(branch.closedDays) &&
                          branch.closedDays.length > 0 && (
                            <span className="rounded-lg border border-rose-200 bg-rose-50 px-2.5 py-1 text-xs font-semibold text-rose-700">
                              Leave: {branch.closedDays.join(', ')}
                            </span>
                          )}
                      </div>
                    )}
                </div>
              </div>

              {/* Action Bar: Uniform h-9 Height & Clean Left/Right Alignment */}
              <div className="mt-5 flex flex-col gap-3 border-t border-slate-100 pt-4 xl:flex-row xl:items-center xl:justify-between">
                {/* Left Group: Hours Mode + Tags */}
                <div className="flex flex-wrap items-center gap-2">
                  <div className="inline-flex h-9 items-center rounded-xl border border-slate-200 bg-slate-100 p-0.5">
                    {(
                      [
                        { key: 'AUTO', label: 'Following Hours' },
                        { key: 'FORCE_OPEN', label: 'Open Now' },
                        { key: 'FORCE_CLOSED', label: 'Closed Now' },
                      ] as const
                    ).map((opt) => {
                      const active = (branch.overrideMode ?? 'AUTO') === opt.key;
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
                          disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                          onClick={() => setBranchOverrideMode(branch, opt.key)}
                          className={`inline-flex h-full items-center gap-1 rounded-lg px-3 text-xs font-bold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                            active ? activeCls : 'text-slate-600 hover:text-slate-900'
                          }`}
                        >
                          {busyBranchKey === `${branch.id}:${opt.key}` && (
                            <Loader2 className="h-3 w-3 animate-spin" />
                          )}
                          {opt.label}
                        </button>
                      );
                    })}
                  </div>

                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchBadge(branch, 'isStarRated')}
                    className={`inline-flex h-9 items-center gap-1 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isStarRated
                        ? 'border-amber-300 bg-amber-100 text-amber-900'
                        : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                    }`}
                  >
                    {busyBranchKey === `${branch.id}:isStarRated` && (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    )}
                    {branch.isStarRated ? '★ Star Rated' : '☆ Star Rated'}
                  </button>

                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchBadge(branch, 'isPureVeg')}
                    className={`inline-flex h-9 items-center gap-1.5 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isPureVeg
                        ? 'border-emerald-300 bg-emerald-100 text-emerald-800'
                        : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                    }`}
                  >
                    {busyBranchKey === `${branch.id}:isPureVeg` ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : (
                      <span
                        className={`h-2 w-2 rounded-full ${
                          branch.isPureVeg ? 'bg-emerald-600' : 'bg-slate-300'
                        }`}
                      />
                    )}
                    Pure Veg
                  </button>

                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchBadge(branch, 'isSeafood')}
                    className={`inline-flex h-9 items-center gap-1 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isSeafood
                        ? 'border-cyan-300 bg-cyan-100 text-cyan-900'
                        : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                    }`}
                  >
                    {busyBranchKey === `${branch.id}:isSeafood` && (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    )}
                    Seafood
                  </button>

                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchBadge(branch, 'isSweets')}
                    className={`inline-flex h-9 items-center gap-1 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isSweets
                        ? 'border-pink-300 bg-pink-100 text-pink-900'
                        : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                    }`}
                  >
                    {busyBranchKey === `${branch.id}:isSweets` && (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    )}
                    Sweets
                  </button>

                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchBadge(branch, 'isDelayed')}
                    className={`inline-flex h-9 items-center gap-1.5 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isDelayed
                        ? 'border-red-600 bg-red-600 text-white shadow-2xs'
                        : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                    }`}
                    title="Shows 'In Hours – Orders May Be Delayed' badge in the customer app when open"
                  >
                    {busyBranchKey === `${branch.id}:isDelayed` ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : (
                      <Clock className="h-3.5 w-3.5" />
                    )}
                    {branch.isDelayed ? 'Rush / Delayed ON' : 'Rush / Delayed'}
                  </button>
                </div>

                {/* Right Group: Management Actions */}
                <div className="flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    disabled={busyBranchKey?.startsWith(`${branch.id}:`) ?? false}
                    onClick={() => toggleBranchService(branch)}
                    className={`inline-flex h-9 items-center gap-1.5 rounded-xl border px-3 text-xs font-semibold whitespace-nowrap transition disabled:cursor-not-allowed disabled:opacity-60 ${
                      branch.isServiceActive
                        ? 'border-emerald-200 bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
                        : 'border-rose-200 bg-rose-50 text-rose-700 hover:bg-rose-100'
                    }`}
                  >
                    {busyBranchKey === `${branch.id}:service` && (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    )}
                    {branch.isServiceActive ? 'Service Active' : 'Deactivated'}
                  </button>
                  <button
                    type="button"
                    onClick={() => openEditLocation(branch)}
                    className="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-300 bg-white px-3 text-xs font-semibold whitespace-nowrap text-slate-700 transition hover:bg-slate-50"
                  >
                    <Pencil className="h-3.5 w-3.5" /> Edit
                  </button>
                  <button
                    type="button"
                    onClick={() => openAddAccountForBranch(branch.id)}
                    className="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-300 bg-white px-3 text-xs font-semibold whitespace-nowrap text-slate-700 transition hover:bg-slate-50"
                  >
                    <UserPlus className="h-3.5 w-3.5" /> Add Login
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDeleteBranch(branch)}
                    className="inline-flex h-9 items-center gap-1.5 rounded-xl border border-rose-200 bg-white px-3 text-xs font-semibold whitespace-nowrap text-rose-600 transition hover:bg-rose-50"
                  >
                    <Trash2 className="h-3.5 w-3.5" /> Delete
                  </button>
                </div>
              </div>

              {/* Branch Login Credentials */}
              <div className="mt-4 border-t border-slate-100 pt-3">
                <p className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-400">
                  Branch Portal Logins ({branch.admins.length})
                </p>
                {branch.admins.length === 0 ? (
                  <p className="text-xs text-slate-400">
                    No branch login created yet. Click &ldquo;Add Login&rdquo; above.
                  </p>
                ) : (
                  <div className="flex flex-wrap gap-2">
                    {branch.admins.map((admin) => (
                      <div
                        key={admin.id}
                        className="flex items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2 text-xs"
                      >
                        <div>
                          <span className="font-semibold text-slate-800">
                            {admin.name}
                          </span>
                          <span className="ml-1.5 text-slate-500">
                            ({admin.email})
                          </span>
                        </div>
                        <button
                          onClick={() =>
                            toggleAccountActive(
                              branch.id,
                              admin.id,
                              admin.isActive
                            )
                          }
                          className={`rounded px-2 py-0.5 font-semibold ${
                            admin.isActive
                              ? 'bg-emerald-100 text-emerald-700'
                              : 'bg-red-100 text-red-700'
                          }`}
                        >
                          {admin.isActive ? 'Active' : 'Disabled'}
                        </button>
                        <button
                          onClick={() => {
                            setResetTarget({
                              branchId: branch.id,
                              userId: admin.id,
                              email: admin.email,
                            });
                            setResetPasswordValue('');
                          }}
                          className="inline-flex items-center gap-1 rounded bg-white px-2 py-0.5 font-medium text-slate-700 shadow-sm hover:bg-slate-100"
                        >
                          <KeyRound className="h-3 w-3" /> Password
                        </button>
                        <button
                          onClick={() =>
                            handleDeleteAccount(branch.id, admin.id, admin.email)
                          }
                          title="Remove login"
                          className="rounded p-1 text-slate-400 hover:text-red-600"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </div>
          ))
        )}
        </div>
      )}

      {/* Full Right-Page Add / Edit Location Form */}
      {showLocationModal && (
        <div className="space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <button
                type="button"
                onClick={() => setShowLocationModal(false)}
                className="inline-flex items-center gap-1.5 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50"
              >
                <ArrowLeft className="h-4 w-4" /> Back
              </button>
              <div>
                <h1 className="text-2xl font-bold text-slate-900">
                  {editingBranch ? 'Edit Location & Shop' : 'Add New Location'}
                </h1>
                <p className="text-sm text-slate-500">
                  Configure map coordinates, delivery radius, per-km fee,
                  timings, and branch login.
                </p>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">

            <form onSubmit={handleSaveLocation} className="space-y-6">
              {/* Section 1: Location, Radius & Delivery Fee */}
              <div className="space-y-3 rounded-xl border border-slate-200 bg-slate-50/70 p-4">
                <h3 className="text-xs font-bold uppercase tracking-wider text-slate-500">
                  1. Location, Radius &amp; Delivery Fee
                </h3>
                <div className="grid gap-3 sm:grid-cols-3">
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      City Name *
                    </label>
                    <input
                      type="text"
                      required
                      value={cityName}
                      onChange={(e) => setCityName(e.target.value)}
                      placeholder="e.g. Tiruppur"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Max Radius (km) *
                    </label>
                    <input
                      type="number"
                      step="0.5"
                      min="0.5"
                      required
                      value={deliveryRadiusKm}
                      onChange={(e) => setDeliveryRadiusKm(e.target.value)}
                      placeholder="5"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Delivery Charge / km (₹) *
                    </label>
                    <input
                      type="number"
                      min="0"
                      required
                      value={perKmCharge}
                      onChange={(e) => setPerKmCharge(e.target.value)}
                      placeholder="15"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Google Maps Link (Share URL)
                  </label>
                  <div className="flex gap-2">
                    <input
                      type="url"
                      value={mapsUrl}
                      onChange={(e) => setMapsUrl(e.target.value)}
                      onPaste={(e) => {
                        const pasted = e.clipboardData.getData('text');
                        if (pasted) {
                          setTimeout(() => handleExtractCoords(pasted), 50);
                        }
                      }}
                      placeholder="Paste https://maps.app.goo.gl/... or Google Maps URL"
                      className="flex-1 rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                    <button
                      type="button"
                      disabled={extractingMap || !mapsUrl.trim()}
                      onClick={() => handleExtractCoords()}
                      className="inline-flex items-center gap-1.5 rounded-xl bg-slate-900 px-4 py-2 text-xs font-semibold text-white hover:bg-slate-800 disabled:opacity-50"
                    >
                      {extractingMap ? (
                        <Loader2 className="h-3.5 w-3.5 animate-spin" />
                      ) : (
                        <Navigation className="h-3.5 w-3.5" />
                      )}
                      Extract
                    </button>
                  </div>
                </div>

                <div className="grid gap-3 sm:grid-cols-2">
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Latitude *
                    </label>
                    <input
                      type="number"
                      step="any"
                      required
                      value={latitude}
                      onChange={(e) => setLatitude(e.target.value)}
                      placeholder="11.108524"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 font-mono text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Longitude *
                    </label>
                    <input
                      type="number"
                      step="any"
                      required
                      value={longitude}
                      onChange={(e) => setLongitude(e.target.value)}
                      placeholder="77.341066"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 font-mono text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                </div>
                <p className="text-[11px] text-slate-500">
                  Customers farther than <strong>{deliveryRadiusKm || 5} km</strong>{' '}
                  will not see this shop. Delivery fee = Distance (km) × ₹
                  {perKmCharge || 15}.
                </p>
              </div>

              {/* Section 2: Restaurant Details & Shop Timings */}
              <div className="space-y-3 rounded-xl border border-slate-200 p-4">
                <h3 className="text-xs font-bold uppercase tracking-wider text-slate-500">
                  2. Restaurant Details &amp; Shop Timings
                </h3>
                <div className="grid gap-3 sm:grid-cols-2">
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Restaurant / Branch Name *
                    </label>
                    <input
                      type="text"
                      required
                      value={branchName}
                      onChange={(e) => setBranchName(e.target.value)}
                      placeholder="e.g. Spice Kitchen"
                      className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-slate-700">
                      Phone Number *
                    </label>
                    <input
                      type="text"
                      required
                      value={branchPhone}
                      onChange={(e) => setBranchPhone(e.target.value)}
                      placeholder="9876543210"
                      className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                    />
                  </div>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Description / Cuisines
                  </label>
                  <input
                    type="text"
                    value={branchDesc}
                    onChange={(e) => setBranchDesc(e.target.value)}
                    placeholder="Biryani, South Indian Meals & Starters"
                    className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-700">
                    Full Address *
                  </label>
                  <input
                    type="text"
                    required
                    value={branchAddress}
                    onChange={(e) => setBranchAddress(e.target.value)}
                    placeholder="42 Avinashi Road, Tiruppur"
                    className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                  />
                </div>

                <div className="grid gap-3 sm:grid-cols-2">
                  <ImageUploader
                    label="Branch Cover Image"
                    folder="eatsquad/branches"
                    value={branchImageUrl}
                    onChange={setBranchImageUrl}
                  />
                  <div className="flex flex-col justify-between">
                    <div>
                      <label className="mb-1 block text-xs font-semibold text-slate-700">
                        WhatsApp Number
                      </label>
                      <input
                        type="text"
                        value={branchWhatsapp}
                        onChange={(e) => setBranchWhatsapp(e.target.value)}
                        placeholder="Optional"
                        className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                      />
                    </div>
                    <label className="mt-3 flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2.5 text-sm font-medium text-slate-700">
                      <input
                        type="checkbox"
                        checked={branchIsOpen}
                        onChange={(e) => setBranchIsOpen(e.target.checked)}
                        className="h-4 w-4 accent-amber-500"
                      />
                      Open for customer orders
                    </label>
                  </div>
                </div>

                {/* Multi-Slot Shop Timings */}
                <div className="border-t border-slate-100 pt-3">
                  <div className="mb-2 flex items-center justify-between">
                    <label className="text-xs font-bold uppercase tracking-wide text-slate-600">
                      Shop Timings ({timings.length}{' '}
                      {timings.length === 1 ? 'slot' : 'slots'})
                    </label>
                    <button
                      type="button"
                      onClick={addTimingSlot}
                      className="inline-flex items-center gap-1 rounded-lg bg-amber-50 px-2.5 py-1 text-xs font-semibold text-amber-800 hover:bg-amber-100"
                    >
                      <Plus className="h-3.5 w-3.5" /> Add Timing Slot
                    </button>
                  </div>
                  <div className="space-y-2">
                    {timings.map((slot, idx) => (
                      <div
                        key={idx}
                        className="flex flex-wrap items-center gap-2 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2"
                      >
                        <span className="text-xs font-semibold text-slate-500">
                          Slot {idx + 1}
                        </span>
                        <input
                          type="time"
                          required
                          value={slot.open}
                          onChange={(e) =>
                            updateTimingSlot(idx, 'open', e.target.value)
                          }
                          className="rounded-lg border border-slate-300 bg-white px-2.5 py-1 text-xs font-medium"
                        />
                        <span className="text-xs text-slate-400">to</span>
                        <input
                          type="time"
                          required
                          value={slot.close}
                          onChange={(e) =>
                            updateTimingSlot(idx, 'close', e.target.value)
                          }
                          className="rounded-lg border border-slate-300 bg-white px-2.5 py-1 text-xs font-medium"
                        />
                        {timings.length > 1 && (
                          <button
                            type="button"
                            onClick={() => removeTimingSlot(idx)}
                            className="ml-auto rounded p-1 text-slate-400 hover:text-red-600"
                            title="Remove timing slot"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </button>
                        )}
                      </div>
                    ))}
                  </div>
                </div>

                {/* Weekly Leave / Closed Days */}
                <div className="border-t border-slate-100 pt-3">
                  <label className="mb-1.5 block text-xs font-bold uppercase tracking-wide text-slate-600">
                    Weekly Leave / Closed Days (Optional)
                  </label>
                  <p className="mb-2 text-[11px] text-slate-400">
                    Shop automatically shows <strong>Closed</strong> on selected leave
                    days and outside the timing slots above (IST).
                  </p>
                  <div className="flex flex-wrap gap-2">
                    {WEEKDAY_OPTIONS.map((d) => {
                      const selected = closedDays.includes(d.key);
                      return (
                        <button
                          key={d.key}
                          type="button"
                          onClick={() => toggleClosedDay(d.key)}
                          className={`rounded-xl border px-3 py-1.5 text-xs font-semibold transition ${
                            selected
                              ? 'border-red-300 bg-red-50 text-red-700'
                              : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                          }`}
                        >
                          {d.label}
                        </button>
                      );
                    })}
                  </div>
                </div>
              </div>

              {/* Section 3: Branch Admin Login (on create) */}
              {!editingBranch && (
                <div className="space-y-3 rounded-xl border border-slate-200 p-4">
                  <div className="flex items-center justify-between">
                    <h3 className="text-xs font-bold uppercase tracking-wider text-slate-500">
                      3. Branch Admin Login
                    </h3>
                    <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-slate-700">
                      <input
                        type="checkbox"
                        checked={createLoginNow}
                        onChange={(e) => setCreateLoginNow(e.target.checked)}
                        className="h-4 w-4 accent-amber-500"
                      />
                      Create login now
                    </label>
                  </div>

                  {createLoginNow && (
                    <div className="grid gap-3 sm:grid-cols-2">
                      <div>
                        <label className="mb-1 block text-xs font-semibold text-slate-700">
                          Manager Name *
                        </label>
                        <input
                          type="text"
                          required={createLoginNow}
                          value={accountName}
                          onChange={(e) => setAccountName(e.target.value)}
                          placeholder="e.g. Karthik"
                          className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                        />
                      </div>
                      <div>
                        <label className="mb-1 block text-xs font-semibold text-slate-700">
                          Login Email *
                        </label>
                        <input
                          type="email"
                          required={createLoginNow}
                          value={accountEmail}
                          onChange={(e) => setAccountEmail(e.target.value)}
                          placeholder="spice@eatsquad.in"
                          className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                        />
                      </div>
                      <div className="sm:col-span-2">
                        <label className="mb-1 block text-xs font-semibold text-slate-700">
                          Password *
                        </label>
                        <PasswordInput
                          required={createLoginNow}
                          minLength={6}
                          value={accountPassword}
                          onChange={(e) => setAccountPassword(e.target.value)}
                          placeholder="Minimum 6 characters"
                          className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                        />
                      </div>
                    </div>
                  )}
                </div>
              )}

              <div className="flex justify-end gap-2 border-t border-slate-100 pt-4">
                <button
                  type="button"
                  onClick={() => setShowLocationModal(false)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-amber-400 px-5 py-2 text-sm font-bold text-slate-900 hover:bg-amber-300 disabled:opacity-60"
                >
                  {saving
                    ? 'Saving...'
                    : editingBranch
                      ? 'Save Changes'
                      : 'Save Location'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Standalone Add Branch Login Modal (for existing branches) */}
      {showAccountModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
            <h2 className="mb-4 text-lg font-bold text-slate-900">
              Add Branch Admin Login
            </h2>
            <form onSubmit={handleCreateAccount} className="space-y-4">
              <div>
                <label className="mb-1 block text-sm font-medium text-slate-700">
                  Manager Name
                </label>
                <input
                  type="text"
                  required
                  value={accountName}
                  onChange={(e) => setAccountName(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="mb-1 block text-sm font-medium text-slate-700">
                  Login Email
                </label>
                <input
                  type="email"
                  required
                  value={accountEmail}
                  onChange={(e) => setAccountEmail(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="mb-1 block text-sm font-medium text-slate-700">
                  Password
                </label>
                <PasswordInput
                  required
                  minLength={6}
                  value={accountPassword}
                  onChange={(e) => setAccountPassword(e.target.value)}
                  placeholder="Minimum 6 characters"
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setShowAccountModal(false)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-amber-400 px-4 py-2 text-sm font-bold text-slate-900 hover:bg-amber-300"
                >
                  {saving ? 'Creating...' : 'Create Login'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Reset Branch Password Modal */}
      {resetTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
            <h2 className="mb-1 text-lg font-bold text-slate-900">
              Change Branch Password
            </h2>
            <p className="mb-4 text-xs text-slate-500">
              Set a new password for {resetTarget.email}
            </p>
            <form onSubmit={handleResetPassword} className="space-y-4">
              <div>
                <label className="mb-1 block text-sm font-medium text-slate-700">
                  New Password
                </label>
                <PasswordInput
                  required
                  minLength={6}
                  value={resetPasswordValue}
                  onChange={(e) => setResetPasswordValue(e.target.value)}
                  placeholder="Minimum 6 characters"
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setResetTarget(null)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-amber-400 px-4 py-2 text-sm font-bold text-slate-900 hover:bg-amber-300"
                >
                  {saving ? 'Updating...' : 'Update Password'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
