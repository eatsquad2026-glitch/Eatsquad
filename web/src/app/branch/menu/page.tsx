'use client';

import React, { useEffect, useMemo, useState } from 'react';
import {
  Plus,
  Pencil,
  Trash2,
  Search,
  UtensilsCrossed,
  FolderPlus,
  X,
} from 'lucide-react';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

interface BranchCategory {
  id: string;
  name: string;
  branchId: string | null;
}

interface BranchMenuItem {
  id: string;
  name: string;
  description: string | null;
  imageUrl: string | null;
  price: number;
  isVeg: boolean;
  isAvailable: boolean;
  category: { id: string; name: string };
}

export default function BranchMenuPage() {
  const [categories, setCategories] = useState<BranchCategory[]>([]);
  const [items, setItems] = useState<BranchMenuItem[]>([]);
  const [error, setError] = useState<string | null>(null);

  // Filters
  const [categoryFilter, setCategoryFilter] = useState('');
  const [dietFilter, setDietFilter] = useState<'ALL' | 'VEG' | 'NON_VEG'>('ALL');
  const [searchQuery, setSearchQuery] = useState('');

  // Category Modals
  const [showAddCatModal, setShowAddCatModal] = useState(false);
  const [catName, setCatName] = useState('');
  const [editingCat, setEditingCat] = useState<BranchCategory | null>(null);
  const [editCatName, setEditCatName] = useState('');

  // Item Modal
  const [showItemModal, setShowItemModal] = useState(false);
  const [editingItem, setEditingItem] = useState<BranchMenuItem | null>(null);
  const [formCategoryId, setFormCategoryId] = useState('');
  const [formName, setFormName] = useState('');
  const [formDesc, setFormDesc] = useState('');
  const [formPrice, setFormPrice] = useState('');
  const [formImageUrl, setFormImageUrl] = useState('');
  const [formIsVeg, setFormIsVeg] = useState(true);
  const [saving, setSaving] = useState(false);

  const loadData = async () => {
    const [cRes, mRes] = await Promise.all([
      apiFetch<{ categories: BranchCategory[] }>('/api/branch/categories'),
      apiFetch<{ items: BranchMenuItem[] }>('/api/branch/menu'),
    ]);
    setCategories(cRes.categories);
    setItems(mRes.items);
  };

  useEffect(() => {
    let active = true;
    Promise.all([
      apiFetch<{ categories: BranchCategory[] }>('/api/branch/categories'),
      apiFetch<{ items: BranchMenuItem[] }>('/api/branch/menu'),
    ])
      .then(([cRes, mRes]) => {
        if (!active) return;
        setCategories(cRes.categories);
        setItems(mRes.items);
      })
      .catch((e) => {
        if (active) setError(e.message);
      });
    return () => {
      active = false;
    };
  }, []);

  const filteredItems = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return items.filter((item) => {
      if (categoryFilter && item.category.id !== categoryFilter) return false;
      if (dietFilter === 'VEG' && !item.isVeg) return false;
      if (dietFilter === 'NON_VEG' && item.isVeg) return false;
      if (q) {
        const matchName = item.name.toLowerCase().includes(q);
        const matchDesc = item.description?.toLowerCase().includes(q) ?? false;
        const matchCat = item.category.name.toLowerCase().includes(q);
        if (!matchName && !matchDesc && !matchCat) return false;
      }
      return true;
    });
  }, [items, categoryFilter, dietFilter, searchQuery]);

  const openAddItemModal = () => {
    setEditingItem(null);
    setFormCategoryId(categoryFilter || categories[0]?.id || '');
    setFormName('');
    setFormDesc('');
    setFormPrice('');
    setFormImageUrl('');
    setFormIsVeg(true);
    setShowItemModal(true);
  };

  const openEditItemModal = (item: BranchMenuItem) => {
    setEditingItem(item);
    setFormCategoryId(item.category.id);
    setFormName(item.name);
    setFormDesc(item.description ?? '');
    setFormPrice(String(item.price));
    setFormImageUrl(item.imageUrl ?? '');
    setFormIsVeg(item.isVeg);
    setShowItemModal(true);
  };

  const handleSaveItem = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSaving(true);
    try {
      if (editingItem) {
        await apiFetch(`/api/branch/menu/${editingItem.id}`, {
          method: 'PATCH',
          body: JSON.stringify({
            categoryId: formCategoryId,
            name: formName,
            description: formDesc || null,
            imageUrl: formImageUrl || null,
            price: Number(formPrice),
            isVeg: formIsVeg,
          }),
        });
      } else {
        await apiFetch('/api/branch/menu', {
          method: 'POST',
          body: JSON.stringify({
            categoryId: formCategoryId,
            name: formName,
            description: formDesc || null,
            imageUrl: formImageUrl || null,
            price: Number(formPrice),
            isVeg: formIsVeg,
          }),
        });
      }
      setShowItemModal(false);
      setEditingItem(null);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to save item');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteItem = async (item: BranchMenuItem) => {
    if (!window.confirm(`Delete "${item.name}"?`)) return;
    setError(null);
    try {
      await apiFetch(`/api/branch/menu/${item.id}`, { method: 'DELETE' });
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete item');
    }
  };

  const toggleAvailability = async (item: BranchMenuItem) => {
    await apiFetch(`/api/branch/menu/${item.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isAvailable: !item.isAvailable }),
    });
    await loadData();
  };

  const handleAddCategory = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setSaving(true);
    try {
      await apiFetch('/api/branch/categories', {
        method: 'POST',
        body: JSON.stringify({ name: catName }),
      });
      setCatName('');
      setShowAddCatModal(false);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to add category');
    } finally {
      setSaving(false);
    }
  };

  const handleSaveCategoryEdit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingCat) return;
    setError(null);
    setSaving(true);
    try {
      await apiFetch(`/api/branch/categories/${editingCat.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ name: editCatName }),
      });
      setEditingCat(null);
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to update category');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteCategory = async (cat: BranchCategory) => {
    if (!window.confirm(`Delete category "${cat.name}"?`)) return;
    setError(null);
    try {
      await apiFetch(`/api/branch/categories/${cat.id}`, { method: 'DELETE' });
      if (categoryFilter === cat.id) setCategoryFilter('');
      await loadData();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Failed to delete category');
    }
  };

  return (
    <div className="space-y-5">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold tracking-tight text-slate-900">
              Branch Menu Management
            </h1>
            <p className="mt-0.5 text-sm text-slate-500">
              Manage your restaurant&apos;s food categories, item pricing, photos, and live stock availability.
            </p>
          </div>
          <div className="grid grid-cols-2 gap-2.5 sm:flex sm:flex-wrap sm:items-center">
            <button
              type="button"
              onClick={() => {
                setCatName('');
                setShowAddCatModal(true);
              }}
              className="inline-flex items-center justify-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-sm font-semibold text-slate-700 shadow-2xs transition hover:bg-slate-50"
            >
              <FolderPlus className="h-4 w-4 shrink-0 text-slate-500" />
              <span className="truncate">New Category</span>
            </button>
            <button
              type="button"
              onClick={openAddItemModal}
              disabled={categories.length === 0}
              className="inline-flex items-center justify-center gap-2 rounded-xl bg-amber-400 px-4 py-2.5 text-sm font-bold text-slate-950 shadow-2xs transition hover:bg-amber-500 disabled:opacity-50"
            >
              <Plus className="h-4 w-4 shrink-0" />
              <span className="truncate">Add Food Item</span>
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

        {/* Categories Strip */}
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs">
          <div className="mb-2.5 flex items-center justify-between">
            <span className="text-xs font-bold uppercase tracking-wider text-slate-500">
              Categories ({categories.length})
            </span>
            {categoryFilter && (
              <button
                type="button"
                onClick={() => setCategoryFilter('')}
                className="text-xs font-semibold text-amber-600 hover:underline"
              >
                Reset filter
              </button>
            )}
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              onClick={() => setCategoryFilter('')}
              className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition ${
                categoryFilter === ''
                  ? 'bg-slate-900 text-white'
                  : 'border border-slate-200 bg-slate-50 text-slate-700 hover:bg-slate-100'
              }`}
            >
              All Categories
            </button>
            {categories.map((c) => {
              const active = categoryFilter === c.id;
              return (
                <div
                  key={c.id}
                  className={`inline-flex items-center rounded-lg border text-xs transition ${
                    active
                      ? 'border-amber-400 bg-amber-50 text-slate-950'
                      : 'border-slate-200 bg-white text-slate-700 hover:border-slate-300'
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => setCategoryFilter(active ? '' : c.id)}
                    className="flex items-center gap-1.5 px-3 py-1.5 font-semibold"
                  >
                    <span>{c.name}</span>
                    {!c.branchId && (
                      <span className="rounded bg-slate-100 px-1.5 py-0.5 text-[10px] font-medium text-slate-500">
                        Global
                      </span>
                    )}
                  </button>
                  {c.branchId && (
                    <div className="flex items-center border-l border-slate-200 pr-1.5 pl-1">
                      <button
                        type="button"
                        onClick={() => {
                          setEditingCat(c);
                          setEditCatName(c.name);
                        }}
                        title="Rename category"
                        className="rounded p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
                      >
                        <Pencil className="h-3 w-3" />
                      </button>
                      <button
                        type="button"
                        onClick={() => handleDeleteCategory(c)}
                        title="Delete category"
                        className="rounded p-1 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                      >
                        <Trash2 className="h-3 w-3" />
                      </button>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>

        {/* Table Card */}
        <div className="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-2xs">
          <div className="flex flex-col gap-3 border-b border-slate-200 bg-slate-50/60 p-4 sm:flex-row sm:items-center sm:justify-between">
            <div className="relative w-full sm:max-w-md">
              <Search className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-400" />
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Search menu items..."
                className="w-full rounded-lg border border-slate-300 bg-white py-2 pr-3.5 pl-10 text-sm text-slate-900 placeholder:text-slate-400 focus:border-amber-500 focus:outline-none"
              />
            </div>

            <div className="flex items-center justify-between gap-2.5 sm:justify-start">
              <div className="inline-flex rounded-lg border border-slate-300 bg-white p-0.5 text-xs font-semibold">
                <button
                  type="button"
                  onClick={() => setDietFilter('ALL')}
                  className={`rounded-md px-3 py-1.5 transition ${
                    dietFilter === 'ALL' ? 'bg-slate-900 text-white' : 'text-slate-600 hover:text-slate-900'
                  }`}
                >
                  All
                </button>
                <button
                  type="button"
                  onClick={() => setDietFilter('VEG')}
                  className={`rounded-md px-3 py-1.5 transition ${
                    dietFilter === 'VEG' ? 'bg-emerald-600 text-white' : 'text-slate-600 hover:text-slate-900'
                  }`}
                >
                  Veg
                </button>
                <button
                  type="button"
                  onClick={() => setDietFilter('NON_VEG')}
                  className={`rounded-md px-3 py-1.5 transition ${
                    dietFilter === 'NON_VEG' ? 'bg-rose-600 text-white' : 'text-slate-600 hover:text-slate-900'
                  }`}
                >
                  Non-Veg
                </button>
              </div>
              <span className="text-xs font-medium text-slate-500">
                {filteredItems.length} {filteredItems.length === 1 ? 'item' : 'items'}
              </span>
            </div>
          </div>

          {/* Mobile Card List (< md) */}
          <div className="divide-y divide-slate-100 md:hidden">
            {filteredItems.map((item) => (
              <div key={item.id} className="space-y-3 p-4">
                <div className="flex items-start gap-3">
                  {item.imageUrl ? (
                    /* eslint-disable-next-line @next/next/no-img-element */
                    <img
                      src={item.imageUrl}
                      alt={item.name}
                      className="h-14 w-14 shrink-0 rounded-xl border border-slate-200 object-cover"
                    />
                  ) : (
                    <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-slate-50 text-slate-400">
                      <UtensilsCrossed className="h-5 w-5" />
                    </div>
                  )}
                  <div className="min-w-0 flex-1">
                    <div className="flex items-start justify-between gap-2">
                      <div className="flex items-center gap-1.5 min-w-0">
                        <span
                          className={`h-2.5 w-2.5 shrink-0 rounded-full ${
                            item.isVeg ? 'bg-emerald-600' : 'bg-rose-600'
                          }`}
                        />
                        <span className="truncate font-bold text-slate-900">{item.name}</span>
                      </div>
                      <span className="shrink-0 text-base font-extrabold text-slate-900">
                        ₹{item.price}
                      </span>
                    </div>
                    <div className="mt-1">
                      <span className="rounded bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-700">
                        {item.category.name}
                      </span>
                    </div>
                    {item.description && (
                      <p className="mt-1 line-clamp-2 text-xs text-slate-500">{item.description}</p>
                    )}
                  </div>
                </div>

                <div className="flex items-center justify-between gap-2 pt-1">
                  <button
                    type="button"
                    onClick={() => toggleAvailability(item)}
                    className={`rounded-full px-3 py-1.5 text-xs font-semibold ${
                      item.isAvailable
                        ? 'bg-emerald-100 text-emerald-800'
                        : 'bg-slate-200 text-slate-600'
                    }`}
                  >
                    {item.isAvailable ? 'Available' : 'Out of Stock'}
                  </button>
                  <div className="flex items-center gap-1.5">
                    <button
                      type="button"
                      onClick={() => openEditItemModal(item)}
                      className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700"
                    >
                      <Pencil className="h-3.5 w-3.5 text-slate-500" />
                      Edit
                    </button>
                    <button
                      type="button"
                      onClick={() => handleDeleteItem(item)}
                      className="inline-flex items-center gap-1 rounded-lg border border-rose-200 bg-rose-50 px-3 py-1.5 text-xs font-semibold text-rose-700"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                      Delete
                    </button>
                  </div>
                </div>
              </div>
            ))}
            {filteredItems.length === 0 && (
              <div className="py-10 text-center px-4">
                <UtensilsCrossed className="mx-auto h-8 w-8 text-slate-300" />
                <div className="mt-2 text-sm font-semibold text-slate-700">No menu items found</div>
                <p className="mt-0.5 text-xs text-slate-400">
                  Tap &ldquo;Add Food Item&rdquo; to build your branch catalog.
                </p>
              </div>
            )}
          </div>

          <div className="hidden overflow-x-auto md:block">
            <table className="w-full border-collapse text-left text-sm">
              <thead>
                <tr className="border-b border-slate-200 bg-slate-50/40 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                  <th className="py-3.5 pr-4 pl-5">Food Item</th>
                  <th className="px-4 py-3.5">Category</th>
                  <th className="px-4 py-3.5 text-center">Dietary</th>
                  <th className="px-4 py-3.5 text-right">Price</th>
                  <th className="px-4 py-3.5 text-center">Availability</th>
                  <th className="py-3.5 pr-5 pl-4 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredItems.map((item) => (
                  <tr key={item.id} className="transition hover:bg-slate-50/70">
                    <td className="py-3.5 pr-4 pl-5 align-middle">
                      <div className="flex items-center gap-3.5">
                        {item.imageUrl ? (
                          /* eslint-disable-next-line @next/next/no-img-element */
                          <img
                            src={item.imageUrl}
                            alt={item.name}
                            className="h-11 w-11 shrink-0 rounded-lg border border-slate-200 object-cover"
                          />
                        ) : (
                          <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-lg border border-slate-200 bg-slate-50 text-slate-400">
                            <UtensilsCrossed className="h-4 w-4" />
                          </div>
                        )}
                        <div className="min-w-0">
                          <div className="font-semibold text-slate-900">{item.name}</div>
                          {item.description && (
                            <div className="mt-0.5 max-w-md truncate text-xs text-slate-500">
                              {item.description}
                            </div>
                          )}
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3.5 align-middle">
                      <span className="inline-flex rounded-md bg-slate-100 px-2.5 py-1 text-xs font-medium text-slate-700">
                        {item.category.name}
                      </span>
                    </td>
                    <td className="px-4 py-3.5 text-center align-middle">
                      <span
                        className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          item.isVeg
                            ? 'border border-emerald-200 bg-emerald-50 text-emerald-700'
                            : 'border border-rose-200 bg-rose-50 text-rose-700'
                        }`}
                      >
                        <span className={`h-2 w-2 rounded-full ${item.isVeg ? 'bg-emerald-600' : 'bg-rose-600'}`} />
                        {item.isVeg ? 'Veg' : 'Non-Veg'}
                      </span>
                    </td>
                    <td className="px-4 py-3.5 text-right align-middle font-bold text-slate-900">
                      ₹{item.price}
                    </td>
                    <td className="px-4 py-3.5 text-center align-middle">
                      <button
                        type="button"
                        onClick={() => toggleAvailability(item)}
                        className={`inline-flex items-center rounded-full px-3 py-1 text-xs font-semibold transition ${
                          item.isAvailable
                            ? 'bg-emerald-100 text-emerald-800 hover:bg-emerald-200'
                            : 'bg-slate-200 text-slate-600 hover:bg-slate-300'
                        }`}
                      >
                        {item.isAvailable ? 'Available' : 'Out of Stock'}
                      </button>
                    </td>
                    <td className="py-3.5 pr-5 pl-4 text-right align-middle">
                      <div className="inline-flex items-center justify-end gap-1.5">
                        <button
                          type="button"
                          onClick={() => openEditItemModal(item)}
                          className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-50"
                        >
                          <Pencil className="h-3.5 w-3.5 text-slate-500" />
                          Edit
                        </button>
                        <button
                          type="button"
                          onClick={() => handleDeleteItem(item)}
                          className="inline-flex items-center gap-1 rounded-lg border border-rose-200 bg-rose-50 px-2.5 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-100"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                          Delete
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
                {filteredItems.length === 0 && (
                  <tr>
                    <td colSpan={6} className="py-12 text-center">
                      <UtensilsCrossed className="mx-auto h-8 w-8 text-slate-300" />
                      <div className="mt-2 text-sm font-semibold text-slate-700">No menu items found</div>
                      <p className="mt-0.5 text-xs text-slate-400">
                        Click &ldquo;Add Food Item&rdquo; to build your branch catalog.
                      </p>
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>

        {/* Add / Edit Item Modal */}
        {showItemModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleSaveItem}
              className="flex max-h-[90dvh] w-full max-w-lg flex-col overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex shrink-0 items-center justify-between border-b border-slate-200 px-5 py-4 sm:px-6">
                <h3 className="text-base font-bold text-slate-900">
                  {editingItem ? 'Edit Food Item' : 'Add Food Item'}
                </h3>
                <button
                  type="button"
                  onClick={() => setShowItemModal(false)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-600"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="space-y-4 overflow-y-auto px-5 py-5 sm:px-6">
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Food Category *
                  </label>
                  <select
                    required
                    value={formCategoryId}
                    onChange={(e) => setFormCategoryId(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm text-slate-900 focus:border-amber-500 focus:outline-none"
                  >
                    {categories.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
                  <div className="sm:col-span-2">
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      Item Name *
                    </label>
                    <input
                      type="text"
                      required
                      placeholder="e.g. Chicken Biryani"
                      value={formName}
                      onChange={(e) => setFormName(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:border-amber-500 focus:outline-none"
                    />
                  </div>
                  <div>
                    <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                      Price (₹) *
                    </label>
                    <input
                      type="number"
                      required
                      min={1}
                      placeholder="e.g. 249"
                      value={formPrice}
                      onChange={(e) => setFormPrice(e.target.value)}
                      className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:border-amber-500 focus:outline-none"
                    />
                  </div>
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Dietary Classification *
                  </label>
                  <div className="grid grid-cols-2 gap-2.5">
                    <button
                      type="button"
                      onClick={() => setFormIsVeg(true)}
                      className={`flex items-center justify-center gap-2 rounded-lg border py-2.5 text-xs font-bold transition ${
                        formIsVeg
                          ? 'border-emerald-600 bg-emerald-50 text-emerald-800'
                          : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                      }`}
                    >
                      <span className="h-2.5 w-2.5 rounded-full bg-emerald-600" />
                      Vegetarian
                    </button>
                    <button
                      type="button"
                      onClick={() => setFormIsVeg(false)}
                      className={`flex items-center justify-center gap-2 rounded-lg border py-2.5 text-xs font-bold transition ${
                        !formIsVeg
                          ? 'border-rose-600 bg-rose-50 text-rose-800'
                          : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                      }`}
                    >
                      <span className="h-2.5 w-2.5 rounded-full bg-rose-600" />
                      Non-Vegetarian
                    </button>
                  </div>
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Description
                  </label>
                  <textarea
                    rows={2}
                    placeholder="Short description..."
                    value={formDesc}
                    onChange={(e) => setFormDesc(e.target.value)}
                    className="w-full rounded-lg border border-slate-300 px-3.5 py-2 text-sm text-slate-900 placeholder:text-slate-400 focus:border-amber-500 focus:outline-none"
                  />
                </div>
                <div>
                  <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                    Food Photo
                  </label>
                  <ImageUploader
                    value={formImageUrl}
                    onChange={setFormImageUrl}
                    folder="eatsquad/menu"
                    label="Upload Photo"
                  />
                </div>
              </div>
              <div className="flex shrink-0 items-center justify-end gap-2.5 border-t border-slate-200 bg-slate-50 px-5 py-4 sm:px-6">
                <button
                  type="button"
                  onClick={() => setShowItemModal(false)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950 hover:bg-amber-500 disabled:opacity-60"
                >
                  {saving ? 'Saving...' : editingItem ? 'Save Changes' : 'Add Food Item'}
                </button>
              </div>
            </form>
          </div>
        )}

        {/* Add Category Modal */}
        {showAddCatModal && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleAddCategory}
              className="w-full max-w-sm overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
                <h3 className="text-base font-bold text-slate-900">New Branch Category</h3>
                <button
                  type="button"
                  onClick={() => setShowAddCatModal(false)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="px-6 py-5">
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                  Category Name *
                </label>
                <input
                  type="text"
                  required
                  placeholder="e.g. Specials, Combos"
                  value={catName}
                  onChange={(e) => setCatName(e.target.value)}
                  className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm"
                />
              </div>
              <div className="flex justify-end gap-2 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setShowAddCatModal(false)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950"
                >
                  {saving ? 'Adding...' : 'Create Category'}
                </button>
              </div>
            </form>
          </div>
        )}

        {/* Edit Category Modal */}
        {editingCat && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleSaveCategoryEdit}
              className="w-full max-w-sm overflow-hidden rounded-2xl bg-white shadow-2xl"
            >
              <div className="flex items-center justify-between border-b border-slate-200 px-6 py-4">
                <h3 className="text-base font-bold text-slate-900">Rename Category</h3>
                <button
                  type="button"
                  onClick={() => setEditingCat(null)}
                  className="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="px-6 py-5">
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-slate-600">
                  Category Name *
                </label>
                <input
                  type="text"
                  required
                  value={editCatName}
                  onChange={(e) => setEditCatName(e.target.value)}
                  className="w-full rounded-lg border border-slate-300 px-3.5 py-2.5 text-sm"
                />
              </div>
              <div className="flex justify-end gap-2 border-t border-slate-200 bg-slate-50 px-6 py-4">
                <button
                  type="button"
                  onClick={() => setEditingCat(null)}
                  className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-xs font-semibold text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-lg bg-amber-400 px-5 py-2 text-xs font-bold text-slate-950"
                >
                  Save
                </button>
              </div>
            </form>
          </div>
        )}
      </div>
  );
}
