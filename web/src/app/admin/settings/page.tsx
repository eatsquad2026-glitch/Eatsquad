'use client';

import React, { useEffect, useState } from 'react';
import { Loader2 } from 'lucide-react';
import { PasswordInput } from '@/components/PasswordInput';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

interface Settings {
  minimumOrderAmount: number;
  defaultDeliveryCharge: number;
  supportPhone: string;
  supportWhatsapp: string;
  supportEmail: string;
  aboutText: string;
  isAppDown: boolean;
  appDownMessage: string;
}

interface Banner {
  id: string;
  title: string;
  imageUrl: string;
  isActive: boolean;
}

export default function MainAdminSettingsPage() {
  const [settings, setSettings] = useState<Settings | null>(null);
  const [banners, setBanners] = useState<Banner[]>([]);
  const [loading, setLoading] = useState(true);
  const [savingSettings, setSavingSettings] = useState(false);
  const [pausingApp, setPausingApp] = useState(false);
  const [bannerTitle, setBannerTitle] = useState('');
  const [bannerUrl, setBannerUrl] = useState('');
  const [bannerError, setBannerError] = useState<string | null>(null);
  const [savedMsg, setSavedMsg] = useState<string | null>(null);
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [pwdError, setPwdError] = useState<string | null>(null);
  const [pwdMsg, setPwdMsg] = useState<string | null>(null);

  const loadSettings = async () => {
    const res = await apiFetch<{ settings: Settings; banners: Banner[] }>('/api/admin/settings');
    setSettings(res.settings);
    setBanners(res.banners);
  };

  useEffect(() => {
    let active = true;
    apiFetch<{ settings: Settings; banners: Banner[] }>('/api/admin/settings')
      .then((res) => {
        if (!active) return;
        setSettings(res.settings);
        setBanners(res.banners);
      })
      .catch(console.error)
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!settings || savingSettings) return;
    setSavingSettings(true);
    setSavedMsg(null);
    try {
      await apiFetch('/api/admin/settings', {
        method: 'PATCH',
        body: JSON.stringify(settings),
      });
      setSavedMsg('Platform settings saved.');
    } finally {
      setSavingSettings(false);
    }
  };

  const handleAddBanner = async (e: React.FormEvent) => {
    e.preventDefault();
    setBannerError(null);
    if (!bannerUrl) {
      setBannerError('Please upload a banner image first.');
      return;
    }
    try {
      await apiFetch('/api/admin/banners', {
        method: 'POST',
        body: JSON.stringify({ title: bannerTitle, imageUrl: bannerUrl }),
      });
      setBannerTitle('');
      setBannerUrl('');
      await loadSettings();
    } catch (err) {
      setBannerError(err instanceof Error ? err.message : 'Failed to add banner');
    }
  };

  const handleDeleteBanner = async (id: string) => {
    await apiFetch(`/api/admin/banners?id=${id}`, { method: 'DELETE' });
    await loadSettings();
  };

  const handleChangePassword = async (e: React.FormEvent) => {
    e.preventDefault();
    setPwdError(null);
    setPwdMsg(null);
    try {
      const res = await apiFetch<{ message: string }>('/api/auth/change-password', {
        method: 'PATCH',
        body: JSON.stringify({ currentPassword, newPassword }),
      });
      setPwdMsg(res.message);
      setCurrentPassword('');
      setNewPassword('');
    } catch (err) {
      setPwdError(err instanceof Error ? err.message : 'Failed to change password');
    }
  };

  return (
    <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">Application Settings</h1>
          <p className="text-sm text-slate-500">Manage delivery defaults, minimum order amount, support links, and homepage banners. (Privacy Policy &amp; Terms are managed in code.)</p>
        </div>

        {savedMsg && (
          <div className="rounded-lg border border-emerald-200 bg-emerald-50 px-4 py-2.5 text-sm text-emerald-700">
            {savedMsg}
          </div>
        )}

        {loading && (
          <div className="animate-pulse space-y-4 rounded-xl border border-slate-200 bg-white p-5">
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              {Array.from({ length: 4 }).map((_, idx) => (
                <div key={idx} className="space-y-1.5">
                  <div className="h-3 w-36 rounded bg-slate-200" />
                  <div className="h-10 w-full rounded-lg bg-slate-100" />
                </div>
              ))}
            </div>
            <div className="space-y-1.5">
              <div className="h-3 w-28 rounded bg-slate-200" />
              <div className="h-20 w-full rounded-lg bg-slate-100" />
            </div>
            <div className="h-10 w-36 rounded-lg bg-slate-200" />
          </div>
        )}

        {!loading && settings && (
          <div
            className={`rounded-xl border p-5 transition ${
              settings.isAppDown
                ? 'border-rose-300 bg-rose-50'
                : 'border-slate-200 bg-white'
            }`}
          >
            <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
              <div>
                <div className="flex items-center gap-2">
                  <h2 className="text-base font-bold text-slate-900">
                    Temporary App Down (Maintenance Mode)
                  </h2>
                  <span
                    className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                      settings.isAppDown
                        ? 'bg-rose-600 text-white'
                        : 'bg-emerald-100 text-emerald-700'
                    }`}
                  >
                    {settings.isAppDown ? 'APP PAUSED' : 'APP LIVE'}
                  </span>
                </div>
                <p className="mt-0.5 text-xs text-slate-600">
                  When turned ON, customers see your maintenance message and new orders are temporarily blocked.
                </p>
              </div>
              <button
                type="button"
                disabled={pausingApp}
                onClick={async () => {
                  if (pausingApp) return;
                  const next = !settings.isAppDown;
                  const defaultMsg =
                    'We are temporarily closed for maintenance. Please check back shortly.';
                  const prevSettings = settings;
                  setPausingApp(true);
                  setSavedMsg(null);
                  setSettings({
                    ...settings,
                    isAppDown: next,
                    appDownMessage: settings.appDownMessage || defaultMsg,
                  });
                  try {
                    await apiFetch('/api/admin/settings', {
                      method: 'PATCH',
                      body: JSON.stringify({
                        isAppDown: next,
                        appDownMessage: settings.appDownMessage || defaultMsg,
                      }),
                    });
                    setSavedMsg(
                      next
                        ? 'App is now paused (Maintenance Mode ON).'
                        : 'App is now LIVE again.'
                    );
                  } catch (err) {
                    setSettings(prevSettings);
                    setBannerError(
                      err instanceof Error
                        ? err.message
                        : 'Failed to update app status'
                    );
                  } finally {
                    setPausingApp(false);
                  }
                }}
                className={`inline-flex w-full shrink-0 items-center justify-center gap-1.5 rounded-xl px-4 py-2.5 text-xs font-bold text-white shadow-2xs transition disabled:cursor-not-allowed disabled:opacity-60 sm:w-auto ${
                  settings.isAppDown
                    ? 'bg-emerald-600 hover:bg-emerald-700'
                    : 'bg-rose-600 hover:bg-rose-700'
                }`}
              >
                {pausingApp && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
                {pausingApp
                  ? 'Updating...'
                  : settings.isAppDown
                    ? 'Bring App Back Online'
                    : 'Pause App Temporarily'}
              </button>
            </div>
          </div>
        )}

        {!loading && settings && (
          <form onSubmit={handleSave} className="rounded-xl border border-slate-200 bg-white p-5 space-y-4">
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-slate-500">Minimum Order Amount (₹)</label>
                <input
                  type="number"
                  min={0}
                  placeholder="e.g. 100"
                  value={settings.minimumOrderAmount || ''}
                  onChange={(e) => setSettings({ ...settings, minimumOrderAmount: Number(e.target.value) || 0 })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm placeholder:text-slate-400"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-slate-500">Default Delivery Charge (₹)</label>
                <input
                  type="number"
                  min={0}
                  placeholder="e.g. 40"
                  value={settings.defaultDeliveryCharge || ''}
                  onChange={(e) => setSettings({ ...settings, defaultDeliveryCharge: Number(e.target.value) || 0 })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm placeholder:text-slate-400"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-slate-500">Support Phone</label>
                <input
                  type="text"
                  placeholder="e.g. +91 98765 43210"
                  value={settings.supportPhone}
                  onChange={(e) => setSettings({ ...settings, supportPhone: e.target.value })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm placeholder:text-slate-400"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-slate-500">Support WhatsApp Number</label>
                <input
                  type="text"
                  placeholder="e.g. 919876543210"
                  value={settings.supportWhatsapp}
                  onChange={(e) => setSettings({ ...settings, supportWhatsapp: e.target.value })}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm placeholder:text-slate-400"
                />
              </div>
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-slate-500">About Eatsquad</label>
              <textarea
                rows={3}
                placeholder="Write a short introduction about Eatsquad for your customers..."
                value={settings.aboutText}
                onChange={(e) => setSettings({ ...settings, aboutText: e.target.value })}
                className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm placeholder:text-slate-400"
              />
            </div>

            <button
              type="submit"
              disabled={savingSettings}
              className="inline-flex w-full items-center justify-center gap-1.5 rounded-lg bg-amber-400 px-5 py-2.5 text-sm font-bold text-slate-950 hover:bg-amber-500 disabled:cursor-not-allowed disabled:opacity-60 sm:w-auto"
            >
              {savingSettings && <Loader2 className="h-4 w-4 animate-spin" />}
              {savingSettings ? 'Saving...' : 'Save Settings'}
            </button>
          </form>
        )}

        {/* Banners */}
        <div className="rounded-xl border border-slate-200 bg-white p-5 space-y-4">
          <h2 className="text-base font-bold text-slate-900">Homepage Promotional Banners</h2>
          {bannerError && (
            <div className="rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2 text-sm text-rose-700">
              {bannerError}
            </div>
          )}
          <form onSubmit={handleAddBanner} className="space-y-3">
            <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase text-slate-500">
                  Banner Title *
                </label>
                <input
                  type="text"
                  required
                  placeholder="e.g. Local Favourites"
                  value={bannerTitle}
                  onChange={(e) => setBannerTitle(e.target.value)}
                  className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm placeholder:text-slate-400"
                />
              </div>
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase text-slate-500">
                  Banner Image *
                </label>
                <ImageUploader
                  value={bannerUrl}
                  onChange={setBannerUrl}
                  folder="eatsquad/banners"
                  label="Upload Banner"
                />
              </div>
            </div>
            <button className="w-full rounded-lg bg-slate-900 px-5 py-2.5 text-sm font-bold text-white hover:bg-slate-800 sm:w-auto">
              Add Banner
            </button>
          </form>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {loading &&
              Array.from({ length: 3 }).map((_, idx) => (
                <div
                  key={idx}
                  className="animate-pulse overflow-hidden rounded-lg border border-slate-200 bg-slate-50"
                >
                  <div className="h-28 w-full bg-slate-200" />
                  <div className="flex items-center justify-between p-3">
                    <div className="h-4 w-32 rounded bg-slate-200" />
                    <div className="h-3 w-12 rounded bg-slate-100" />
                  </div>
                </div>
              ))}
            {!loading && banners.map((b) => (
              <div key={b.id} className="overflow-hidden rounded-lg border border-slate-200 bg-slate-50 text-sm">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={b.imageUrl}
                  alt={b.title}
                  className="h-28 w-full object-cover"
                />
                <div className="flex items-center justify-between p-3">
                  <div className="truncate pr-2 font-semibold text-slate-900">{b.title}</div>
                  <button
                    onClick={() => handleDeleteBanner(b.id)}
                    className="text-xs font-semibold text-rose-600 hover:underline"
                  >
                    Remove
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Main Admin Password Change */}
        <div className="rounded-xl border border-slate-200 bg-white p-5 space-y-4">
          <h2 className="text-base font-bold text-slate-900">Main Admin Security &amp; Password</h2>
          {pwdError && (
            <div className="rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2 text-sm text-rose-700">
              {pwdError}
            </div>
          )}
          {pwdMsg && (
            <div className="rounded-lg border border-emerald-200 bg-emerald-50 px-3.5 py-2 text-sm text-emerald-700">
              {pwdMsg}
            </div>
          )}
          <form onSubmit={handleChangePassword} className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-[1fr_1fr_auto] lg:items-end">
            <div>
              <label className="mb-1.5 block text-xs font-semibold uppercase text-slate-500">Current Password</label>
              <PasswordInput
                required
                value={currentPassword}
                onChange={(e) => setCurrentPassword(e.target.value)}
                className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm"
              />
            </div>
            <div>
              <label className="mb-1.5 block text-xs font-semibold uppercase text-slate-500">New Password</label>
              <PasswordInput
                required
                minLength={6}
                value={newPassword}
                onChange={(e) => setNewPassword(e.target.value)}
                className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm"
              />
            </div>
            <button className="w-full rounded-lg bg-slate-900 px-5 py-2.5 text-sm font-bold text-white hover:bg-slate-800 sm:col-span-2 lg:col-span-1 lg:w-auto">
              Update Main Admin Password
            </button>
          </form>
        </div>
      </div>
  );
}
