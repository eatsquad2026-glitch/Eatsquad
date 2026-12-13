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
} from 'lucide-react';
import { PasswordInput } from '@/components/PasswordInput';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

interface City {
  id: string;
  name: string;
  deliveryCharge: number;
  isActive: boolean;
}

interface Branch {
  id: string;
  cityId: string;
  name: string;
  description: string | null;
  imageUrl: string | null;
  address: string;
  phone: string;
  whatsappNumber: string | null;
  isServiceActive: boolean;
  isOpen: boolean;
  city: { name: string };
  admins: { id: string; name: string; email: string; isActive: boolean }[];
}

export default function MainAdminBranchesPage() {
  const [cities, setCities] = useState<City[]>([]);
  const [branches, setBranches] = useState<Branch[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  // City Modal (Add / Edit)
  const [showCityModal, setShowCityModal] = useState(false);
  const [editingCity, setEditingCity] = useState<City | null>(null);
  const [cityName, setCityName] = useState('');
  const [cityCharge, setCityCharge] = useState('');

  // Branch Modal (Add / Edit)
  const [showBranchModal, setShowBranchModal] = useState(false);
  const [editingBranch, setEditingBranch] = useState<Branch | null>(null);
  const [branchCityId, setBranchCityId] = useState('');
  const [branchName, setBranchName] = useState('');
  const [branchDesc, setBranchDesc] = useState('');
  const [branchAddress, setBranchAddress] = useState('');
  const [branchPhone, setBranchPhone] = useState('');
  const [branchWhatsapp, setBranchWhatsapp] = useState('');
  const [branchImageUrl, setBranchImageUrl] = useState('');

  // Branch Login Account Modal
  const [showAccountModal, setShowAccountModal] = useState(false);
  const [accountBranchId, setAccountBranchId] = useState('');
  const [accountName, setAccountName] = useState('');
  const [accountEmail, setAccountEmail] = useState('');
  const [accountPassword, setAccountPassword] = useState('');

  // Change Branch Password Modal
  const [resetTarget, setResetTarget] = useState<{ branchId: string; userId: string; email: string } | null>(null);
  const [resetPasswordValue, setResetPasswordValue] = useState('');

  const [saving, setSaving] = useState(false);

  const loadData = async () => {
    const [cRes, bRes] = await Promise.all([
      apiFetch<{ cities: City[] }>('/api/admin/cities'),
      apiFetch<{ branches: Branch[] }>('/api/admin/branches'),
    ]);
    setCities(cRes.cities);
    setBranches(bRes.branches);
  };

  useEffect(() => {
    let active = true;
    Promise.all([
      apiFetch<{ cities: City[] }>('/api/admin/cities'),
      apiFetch<{ branches: Branch[] }>('/api/admin/branches'),
    ])
      .then(([cRes, bRes]) => {
        if (!active) return;
        setCities(cRes.cities);
        setBranches(bRes.branches);
      })
      .catch((e) => {
        if (active) setError(e.message);
      });
    return () => {
      active = false;
    };
  }, []);

  const openAddCity = () => {
    setEditingCity(null);
    setCityName('');
    setCityCharge('');
    setShowCityModal(true);
  };

  const openEditCity = (city: City) => {
    setEditingCity(city);
    setCityName(city.name);
    setCityCharge(String(city.deliveryCharge));
    setShowCityModal(true);
  };

  const handleSaveCity = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSaving(true);
    try {
      if (editingCity) {
        await apiFetch(`/api/admin/cities/${editingCity.id}`, {
          method: 'PATCH',
          body: JSON.stringify({
            name: cityName,
            deliveryCharge: Number(cityCharge) || 0,
          }),
        });
      } else {
        await apiFetch('/api/admin/cities', {
          method: 'POST',
          body: JSON.stringify({
            name: cityName,
            deliveryCharge: Number(cityCharge) || 0,
          }),
        });
      }
      setShowCityModal(false);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to save city');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteCity = async (city: City) => {
    if (!window.confirm(`Delete city "${city.name}"?`)) return;
    setError(null);
    try {
      await apiFetch(`/api/admin/cities/${city.id}`, { method: 'DELETE' });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete city');
    }
  };

  const toggleCity = async (city: City) => {
    await apiFetch(`/api/admin/cities/${city.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isActive: !city.isActive }),
    });
    await loadData();
  };

  const openAddBranch = () => {
    setEditingBranch(null);
    setBranchCityId(cities[0]?.id || '');
    setBranchName('');
    setBranchDesc('');
    setBranchAddress('');
    setBranchPhone('');
    setBranchWhatsapp('');
    setBranchImageUrl('');
    setShowBranchModal(true);
  };

  const openEditBranch = (b: Branch) => {
    setEditingBranch(b);
    setBranchCityId(b.cityId);
    setBranchName(b.name);
    setBranchDesc(b.description ?? '');
    setBranchAddress(b.address);
    setBranchPhone(b.phone);
    setBranchWhatsapp(b.whatsappNumber ?? '');
    setBranchImageUrl(b.imageUrl ?? '');
    setShowBranchModal(true);
  };

  const handleSaveBranch = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSaving(true);
    try {
      const payload = {
        cityId: branchCityId,
        name: branchName,
        description: branchDesc || null,
        address: branchAddress,
        phone: branchPhone,
        whatsappNumber: branchWhatsapp || null,
        imageUrl: branchImageUrl || null,
      };
      if (editingBranch) {
        await apiFetch(`/api/admin/branches/${editingBranch.id}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
      } else {
        await apiFetch('/api/admin/branches', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
      }
      setShowBranchModal(false);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to save branch');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteBranch = async (branch: Branch) => {
    if (!window.confirm(`Delete branch "${branch.name}" and its menu items?`)) return;
    setError(null);
    try {
      await apiFetch(`/api/admin/branches/${branch.id}`, { method: 'DELETE' });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete branch');
    }
  };

  const toggleBranchService = async (branch: Branch) => {
    await apiFetch(`/api/admin/branches/${branch.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isServiceActive: !branch.isServiceActive }),
    });
    await loadData();
  };

  const openCreateAccountModal = (preselectedBranchId?: string) => {
    setAccountBranchId(preselectedBranchId || branches[0]?.id || '');
    setAccountName('');
    setAccountEmail('');
    setAccountPassword('');
    setShowAccountModal(true);
  };

  const handleCreateAccount = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSaving(true);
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
      setSuccessMsg(`Created branch login for ${accountEmail}`);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to create branch login');
    } finally {
      setSaving(false);
    }
  };

  const toggleBranchAccount = async (branchId: string, userId: string, isActive: boolean) => {
    await apiFetch(`/api/admin/branches/${branchId}/accounts`, {
      method: 'PATCH',
      body: JSON.stringify({ userId, isActive: !isActive }),
    });
    await loadData();
  };

  const handleDeleteBranchAccount = async (branchId: string, userId: string, email: string) => {
    if (!window.confirm(`Delete branch login "${email}"?`)) return;
    setError(null);
    try {
      await apiFetch(`/api/admin/branches/${branchId}/accounts?userId=${userId}`, {
        method: 'DELETE',
      });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete branch login');
    }
  };

  const handleResetBranchPassword = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!resetTarget) return;
    setError(null);
    setSuccessMsg(null);
    setSaving(true);
    try {
      await apiFetch(`/api/admin/branches/${resetTarget.branchId}/accounts`, {
        method: 'PATCH',
        body: JSON.stringify({ userId: resetTarget.userId, newPassword: resetPasswordValue }),
      });
      setSuccessMsg(`Password updated for ${resetTarget.email}`);
      setResetTarget(null);
      setResetPasswordValue('');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to update password');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-5">
        {/* Header */}
        <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold tracking-tight text-slate-900">
              Cities &amp; Restaurant Branches
            </h1>
            <p className="mt-0.5 text-sm text-slate-500">
              Manage service cities, delivery fees, restaurant profiles, and branch login credentials.
            </p>
          </div>
          <div className="grid grid-cols-2 gap-2 sm:flex sm:flex-wrap sm:items-center sm:gap-2.5">
            <button
              type="button"
              onClick={openAddCity}
              className="inline-flex items-center justify-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm font-semibold text-slate-700 shadow-2xs transition hover:bg-slate-50"
            >
              <MapPin className="h-4 w-4 shrink-0 text-slate-500" />
              <span className="truncate">Add City</span>
            </button>
            <button
              type="button"
              onClick={() => openCreateAccountModal()}
              disabled={branches.length === 0}
              className="inline-flex items-center justify-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm font-semibold text-slate-700 shadow-2xs transition hover:bg-slate-50 disabled:opacity-50"
            >
              <UserPlus className="h-4 w-4 shrink-0 text-slate-500" />
              <span className="truncate">Branch Login</span>
            </button>
            <button
              type="button"
              onClick={openAddBranch}
              disabled={cities.length === 0}
              className="col-span-2 inline-flex items-center justify-center gap-2 rounded-xl bg-amber-400 px-4 py-2.5 text-sm font-bold text-slate-950 shadow-2xs transition hover:bg-amber-500 disabled:opacity-50 sm:col-span-1"
            >
              <Plus className="h-4 w-4 shrink-0" />
              <span>Add Branch</span>
            </button>
          </div>
        </div>

        {error && (
          <div className="flex items-center justify-between rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-700">
            <span>{error}</span>
            <button type="button" onClick={() => setError(null)} className="text-rose-500 hover:text-rose-700">
              <X className="h-4 w-4" />
            </button>
          </div>
        )}
        {successMsg && (
          <div className="flex items-center justify-between rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-700">
            <span>{successMsg}</span>
            <button type="button" onClick={() => setSuccessMsg(null)} className="text-emerald-600">
              <X className="h-4 w-4" />
            </button>
          </div>
        )}

        {/* Cities Strip */}
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs">
          <div className="mb-3 flex items-center justify-between">
            <span className="text-xs font-bold uppercase tracking-wider text-slate-500">
              Service Cities ({cities.length})
            </span>
          </div>
          <div className="flex flex-wrap gap-2.5">
            {cities.map((c) => (
              <div
                key={c.id}
                className="inline-flex items-center gap-2.5 rounded-xl border border-slate-200 bg-slate-50/70 px-3.5 py-2 text-sm"
              >
                <MapPin className="h-4 w-4 text-amber-600" />
                <span className="font-semibold text-slate-900">{c.name}</span>
                <span className="rounded bg-white px-2 py-0.5 text-xs font-medium text-slate-600 border border-slate-200">
                  Delivery ₹{c.deliveryCharge}
                </span>
                <button
                  type="button"
                  onClick={() => toggleCity(c)}
                  className={`rounded-full px-2.5 py-0.5 text-xs font-semibold transition ${
                    c.isActive
                      ? 'bg-emerald-100 text-emerald-800 hover:bg-emerald-200'
                      : 'bg-slate-200 text-slate-600 hover:bg-slate-300'
                  }`}
                >
                  {c.isActive ? 'Active' : 'Inactive'}
                </button>
                <div className="flex items-center border-l border-slate-200 pl-1.5">
                  <button
                    type="button"
                    onClick={() => openEditCity(c)}
                    title="Edit city"
                    className="rounded p-1 text-slate-400 hover:bg-white hover:text-slate-700"
                  >
                    <Pencil className="h-3.5 w-3.5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDeleteCity(c)}
                    title="Delete city"
                    className="rounded p-1 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Branches List */}
        <div className="space-y-3">
          {branches.map((b) => (
            <div key={b.id} className="rounded-xl border border-slate-200 bg-white p-5 shadow-2xs">
              <div className="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
                <div className="flex items-start gap-3.5">
                  {b.imageUrl ? (
                    /* eslint-disable-next-line @next/next/no-img-element */
                    <img
                      src={b.imageUrl}
                      alt={b.name}
                      className="h-14 w-14 shrink-0 rounded-xl border border-slate-200 object-cover"
                    />
                  ) : (
                    <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-slate-50 text-slate-400">
                      <Store className="h-6 w-6" />
                    </div>
                  )}
                  <div>
                    <div className="flex flex-wrap items-center gap-2">
                      <h2 className="text-base font-bold text-slate-900">{b.name}</h2>
                      <span className="rounded-md bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-600">
                        {b.city.name}
                      </span>
                      <span
                        className={`rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          b.isOpen ? 'bg-emerald-100 text-emerald-800' : 'bg-slate-200 text-slate-700'
                        }`}
                      >
                        {b.isOpen ? 'Open' : 'Closed'}
                      </span>
                      {!b.isServiceActive && (
                        <span className="rounded-full bg-rose-100 px-2.5 py-0.5 text-xs font-semibold text-rose-700">
                          Service Disabled
                        </span>
                      )}
                    </div>
                    {b.description && <p className="mt-0.5 text-xs font-medium text-slate-600">{b.description}</p>}
                    <div className="mt-1 flex flex-wrap items-center gap-3 text-xs text-slate-500">
                      <span>{b.address}</span>
                      <span className="inline-flex items-center gap-1">
                        <Phone className="h-3 w-3" />
                        {b.phone}
                      </span>
                    </div>
                  </div>
                </div>

                <div className="flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    onClick={() => openCreateAccountModal(b.id)}
                    className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-100"
                  >
                    <UserPlus className="h-3.5 w-3.5 text-slate-500" />
                    Add Login
                  </button>
                  <button
                    type="button"
                    onClick={() => openEditBranch(b)}
                    className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-50"
                  >
                    <Pencil className="h-3.5 w-3.5 text-slate-500" />
                    Edit
                  </button>
                  <button
                    type="button"
                    onClick={() => toggleBranchService(b)}
                    className={`rounded-lg border px-3 py-1.5 text-xs font-semibold transition ${
                      b.isServiceActive
                        ? 'border-amber-200 bg-amber-50 text-amber-800 hover:bg-amber-100'
                        : 'border-emerald-200 bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
                    }`}
                  >
                    {b.isServiceActive ? 'Deactivate' : 'Activate'}
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDeleteBranch(b)}
                    className="inline-flex items-center gap-1 rounded-lg border border-rose-200 bg-rose-50 px-3 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-100"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                    Delete
                  </button>
                </div>
              </div>

              {/* Branch Login Accounts */}
              <div className="mt-4 border-t border-slate-100 pt-3">
                <div className="mb-2 text-[11px] font-bold uppercase tracking-wider text-slate-400">
                  Branch Portal Logins ({b.admins.length})
                </div>
                {b.admins.length > 0 ? (
                  <div className="flex flex-wrap gap-2">
                    {b.admins.map((a) => (
                      <div
                        key={a.id}
                        className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-slate-50/70 px-3 py-1.5"
                      >
                        <span
                          className={`text-xs font-semibold ${
                            a.isActive ? 'text-slate-800' : 'text-slate-400 line-through'
                          }`}
                        >
                          {a.email}
                        </span>
                        <button
                          type="button"
                          onClick={() => toggleBranchAccount(b.id, a.id, a.isActive)}
                          className={`rounded-full px-2 py-0.5 text-[11px] font-semibold ${
                            a.isActive ? 'bg-emerald-100 text-emerald-800' : 'bg-slate-200 text-slate-600'
                          }`}
                        >
                          {a.isActive ? 'Active' : 'Disabled'}
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            setResetTarget({ branchId: b.id, userId: a.id, email: a.email });
                            setResetPasswordValue('');
                          }}
                          className="inline-flex items-center gap-1 rounded border border-slate-300 bg-white px-2 py-0.5 text-[11px] font-semibold text-slate-700 hover:bg-slate-100"
                        >
                          <KeyRound className="h-3 w-3 text-slate-500" />
                          Password
                        </button>
                        <button
                          type="button"
                          onClick={() => handleDeleteBranchAccount(b.id, a.id, a.email)}
                          title="Delete branch login"
                          className="rounded p-0.5 text-slate-400 hover:text-rose-600"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-xs text-slate-400">
                    No branch login created yet — click &ldquo;Add Login&rdquo; to issue credentials.
                  </p>
                )}
              </div>
            </div>
          ))}

          {branches.length === 0 && (
            <div className="rounded-xl border border-slate-200 bg-white py-12 text-center shadow-2xs">
              <Store className="mx-auto h-8 w-8 text-slate-300" />
              <div className="mt-2 text-sm font-semibold text-slate-700">No restaurant branches yet</div>
              <p className="mt-0.5 text-xs text-slate-400">
                Click &ldquo;Add Branch&rdquo; in the top-right to register your first restaurant branch.
              </p>
            </div>
          )}
        </div>

        {/* Add / Edit City Modal */}
        {showCityModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleSaveCity}
              className="w-full max-w-sm overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
                <h3 className="text-base font-bold text-slate-900">
                  {editingCity ? 'Edit Service City' : 'Add Service City'}
                </h3>
                <button
                  type="button"
                  onClick={() => setShowCityModal(false)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-4 px-6 py-5">
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    City Name *
                  </label>
                  <input
                    type="text"
                    required
                    placeholder="e.g. Tiruppur"
                    value={cityName}
                    onChange={(e) => setCityName(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Delivery Charge (₹) *
                  </label>
                  <input
                    type="number"
                    required
                    min={0}
                    placeholder="e.g. 40"
                    value={cityCharge}
                    onChange={(e) => setCityCharge(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
              </div>
              <div className="flex justify-end gap-2.5 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setShowCityModal(false)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500"
                >
                  {saving ? 'Saving...' : editingCity ? 'Save Changes' : 'Add City'}
                </button>
              </div>
            </form>
          </div>
        )}

        {/* Add / Edit Branch Modal */}
        {showBranchModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleSaveBranch}
              className="flex max-h-[90dvh] w-full max-w-lg flex-col overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex shrink-0 items-center justify-between border-b border-slate-200 px-5 py-4 sm:px-6">
                <h3 className="text-base font-bold text-slate-900">
                  {editingBranch ? 'Edit Restaurant Branch' : 'Add Restaurant Branch'}
                </h3>
                <button
                  type="button"
                  onClick={() => setShowBranchModal(false)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-4 overflow-y-auto px-5 py-5 sm:px-6">
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      City *
                    </label>
                    <select
                      value={branchCityId}
                      onChange={(e) => setBranchCityId(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm"
                    >
                      {cities.map((c) => (
                        <option key={c.id} value={c.id}>
                          {c.name}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      Branch Name *
                    </label>
                    <input
                      type="text"
                      required
                      placeholder="e.g. City Cafe"
                      value={branchName}
                      onChange={(e) => setBranchName(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                    />
                  </div>
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Cuisine / Subtitle
                  </label>
                  <input
                    type="text"
                    placeholder="e.g. South Indian Meals • Biryani • Starters"
                    value={branchDesc}
                    onChange={(e) => setBranchDesc(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Full Street Address *
                  </label>
                  <input
                    type="text"
                    required
                    placeholder="Street, Landmark, Area"
                    value={branchAddress}
                    onChange={(e) => setBranchAddress(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      Contact Phone *
                    </label>
                    <input
                      type="text"
                      required
                      placeholder="e.g. +91 98765 43210"
                      value={branchPhone}
                      onChange={(e) => setBranchPhone(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                    />
                  </div>
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      WhatsApp Number
                    </label>
                    <input
                      type="text"
                      placeholder="e.g. 919876543210"
                      value={branchWhatsapp}
                      onChange={(e) => setBranchWhatsapp(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                    />
                  </div>
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Branch Photo
                  </label>
                  <ImageUploader
                    value={branchImageUrl}
                    onChange={setBranchImageUrl}
                    folder="eatsquad/branches"
                    label="Upload Photo"
                  />
                </div>
              </div>
              <div className="flex justify-end gap-2.5 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setShowBranchModal(false)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500"
                >
                  {saving ? 'Saving...' : editingBranch ? 'Save Changes' : 'Create Branch'}
                </button>
              </div>
            </form>
          </div>
        )}

        {/* Create Branch Login Account Modal */}
        {showAccountModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleCreateAccount}
              className="flex max-h-[90dvh] w-full max-w-md flex-col overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex shrink-0 items-center justify-between border-b border-slate-200 px-5 py-4 sm:px-6">
                <h3 className="text-base font-bold text-slate-900">Provision Branch Login</h3>
                <button
                  type="button"
                  onClick={() => setShowAccountModal(false)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-4 overflow-y-auto px-5 py-5 sm:px-6">
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Restaurant Branch *
                  </label>
                  <select
                    value={accountBranchId}
                    onChange={(e) => setAccountBranchId(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm"
                  >
                    {branches.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.name}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Manager Name *
                  </label>
                  <input
                    type="text"
                    required
                    placeholder="e.g. Branch Manager"
                    value={accountName}
                    onChange={(e) => setAccountName(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Login Email *
                  </label>
                  <input
                    type="email"
                    required
                    placeholder="branch@example.com"
                    value={accountEmail}
                    onChange={(e) => setAccountEmail(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Initial Password *
                  </label>
                  <PasswordInput
                    required
                    minLength={6}
                    placeholder="Minimum 6 characters"
                    value={accountPassword}
                    onChange={(e) => setAccountPassword(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
              </div>
              <div className="flex justify-end gap-2.5 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setShowAccountModal(false)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500"
                >
                  {saving ? 'Creating...' : 'Create Branch Login'}
                </button>
              </div>
            </form>
          </div>
        )}

        {/* Change Branch Password Modal */}
        {resetTarget && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleResetBranchPassword}
              className="w-full max-w-sm overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
                <h3 className="text-base font-bold text-slate-900">Change Branch Password</h3>
                <button
                  type="button"
                  onClick={() => setResetTarget(null)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-3 px-6 py-5">
                <p className="text-xs text-slate-500">
                  Updating login password for <span className="font-semibold text-slate-800">{resetTarget.email}</span>
                </p>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    New Password *
                  </label>
                  <PasswordInput
                    required
                    minLength={6}
                    placeholder="Minimum 6 characters"
                    value={resetPasswordValue}
                    onChange={(e) => setResetPasswordValue(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                  />
                </div>
              </div>
              <div className="flex justify-end gap-2.5 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setResetTarget(null)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950"
                >
                  {saving ? 'Saving...' : 'Save Password'}
                </button>
              </div>
            </form>
          </div>
        )}
      </div>
  );
}
