'use client';

import React, { useCallback, useEffect, useMemo, useState } from 'react';
import {
  Plus,
  Pencil,
  Trash2,
  Search,
  UtensilsCrossed,
  X,
  Store,
  Tags,
  Check,
  Loader2,
} from 'lucide-react';
import { ImageUploader } from '@/components/ImageUploader';
import { apiFetch } from '@/lib/client-api';

const SUGGESTED_CATEGORIES = [
  'Biryani',
  'Starters',
  'Parotta',
  'Rice & Noodles',
  'Gravy',
  'Sea food',
  'Sweets',
  'Sandwich',
  'Meals',
  'Drinks',
  'Specials',
] as const;

interface CategoryRecord {
  id: string;
  name: string;
  branchId: string | null;
  sortOrder: number;
  branch?: { id: string; name: string } | null;
  _count?: { menuItems: number };
}

interface MenuItem {
  id: string;
  name: string;
  description: string | null;
  imageUrl: string | null;
  price: number;
  isVeg: boolean;
  isAvailable: boolean;
  isActive: boolean;
  branch: { id: string; name: string };
  category?: { id: string; name: string } | null;
}

export default function MainAdminMenuPage() {
  const [branches, setBranches] = useState<{ id: string; name: string }[]>([]);
  const [categories, setCategories] = useState<CategoryRecord[]>([]);
  const [items, setItems] = useState<MenuItem[]>([]);
  const [error, setError] = useState<string | null>(null);

  // Filters
  const [branchFilter, setBranchFilter] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('');
  const [searchQuery, setSearchQuery] = useState('');
  const [loading, setLoading] = useState(true);

  // Add / Edit Item Modal
  const [showItemModal, setShowItemModal] = useState(false);
  const [editingItem, setEditingItem] = useState<MenuItem | null>(null);
  const [formBranchId, setFormBranchId] = useState('');
  const [formCategoryName, setFormCategoryName] = useState('');
  const [isAddingInlineCategory, setIsAddingInlineCategory] = useState(false);
  const [inlineCategoryInput, setInlineCategoryInput] = useState('');
  const [creatingInlineCat, setCreatingInlineCat] = useState(false);
  const [formName, setFormName] = useState('');
  const [formDesc, setFormDesc] = useState('');
  const [formPrice, setFormPrice] = useState('');
  const [formImageUrl, setFormImageUrl] = useState('');
  const [formIsVeg, setFormIsVeg] = useState(true);
  const [saving, setSaving] = useState(false);

  // Manage Hotel Categories Modal
  const [showCategoriesModal, setShowCategoriesModal] = useState(false);
  const [catModalBranchId, setCatModalBranchId] = useState('');
  const [newCatName, setNewCatName] = useState('');
  const [addingCat, setAddingCat] = useState(false);
  const [editingCatId, setEditingCatId] = useState<string | null>(null);
  const [editingCatName, setEditingCatName] = useState('');
  const [busyCatId, setBusyCatId] = useState<string | null>(null);

  const loadAll = useCallback(async () => {
    const [bRes, cRes, mRes] = await Promise.all([
      apiFetch<{ branches: { id: string; name: string }[] }>('/api/admin/branches'),
      apiFetch<{ categories: CategoryRecord[] }>('/api/admin/categories'),
      apiFetch<{ items: MenuItem[] }>(
        `/api/admin/menu${branchFilter ? `?branchId=${branchFilter}` : ''}`
      ),
    ]);
    setBranches(bRes.branches);
    setCategories(cRes.categories);
    setItems(mRes.items);
  }, [branchFilter]);

  useEffect(() => {
    let active = true;
    Promise.all([
      apiFetch<{ branches: { id: string; name: string }[] }>('/api/admin/branches'),
      apiFetch<{ categories: CategoryRecord[] }>('/api/admin/categories'),
      apiFetch<{ items: MenuItem[] }>(
        `/api/admin/menu${branchFilter ? `?branchId=${branchFilter}` : ''}`
      ),
    ])
      .then(([bRes, cRes, mRes]) => {
        if (!active) return;
        setBranches(bRes.branches);
        setCategories(cRes.categories);
        setItems(mRes.items);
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
  }, [branchFilter]);

  // Distinct category names available for the table filter
  const filterableCategoryNames = useMemo(() => {
    const map = new Map<string, string>();
    for (const c of categories) {
      if (!branchFilter || c.branchId === branchFilter || c.branchId === null) {
        const key = c.name.trim().toLowerCase();
        if (key && !map.has(key)) map.set(key, c.name.trim());
      }
    }
    for (const item of items) {
      if (!item.isActive) continue;
      const name = item.category?.name?.trim();
      if (name) {
        const key = name.toLowerCase();
        if (!map.has(key)) map.set(key, name);
      }
    }
    return Array.from(map.values()).sort((a, b) => a.localeCompare(b));
  }, [categories, items, branchFilter]);

  // Saved categories specifically for the branch selected inside Add/Edit Item modal
  const formBranchSavedCategories = useMemo(() => {
    const seen = new Set<string>();
    const list: string[] = [];
    for (const c of categories) {
      if (c.branchId === formBranchId || c.branchId === null) {
        const trimmed = c.name.trim();
        const lower = trimmed.toLowerCase();
        if (trimmed && !seen.has(lower)) {
          seen.add(lower);
          list.push(trimmed);
        }
      }
    }
    if (formCategoryName.trim()) {
      const lower = formCategoryName.trim().toLowerCase();
      if (!seen.has(lower)) {
        seen.add(lower);
        list.push(formCategoryName.trim());
      }
    }
    return list;
  }, [categories, formBranchId, formCategoryName]);

  const formBranchSuggestions = useMemo(() => {
    const savedLower = new Set(
      formBranchSavedCategories.map((c) => c.toLowerCase())
    );
    return SUGGESTED_CATEGORIES.filter((s) => !savedLower.has(s.toLowerCase()));
  }, [formBranchSavedCategories]);

  // Categories for the selected branch inside Manage Categories modal
  const modalBranchCategories = useMemo(() => {
    return categories.filter((c) => c.branchId === catModalBranchId);
  }, [categories, catModalBranchId]);

  const modalQuickSuggestions = useMemo(() => {
    const existing = new Set(
      modalBranchCategories.map((c) => c.name.trim().toLowerCase())
    );
    return SUGGESTED_CATEGORIES.filter((s) => !existing.has(s.toLowerCase()));
  }, [modalBranchCategories]);

  const filteredItems = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    const catLower = categoryFilter.trim().toLowerCase();
    return items.filter((item) => {
      if (!item.isActive) return false;
      if (catLower) {
        if (catLower === '__uncategorized__') {
          if (item.category?.name) return false;
        } else if ((item.category?.name?.trim().toLowerCase() ?? '') !== catLower) {
          return false;
        }
      }
      if (q) {
        const matchName = item.name.toLowerCase().includes(q);
        const matchDesc = item.description?.toLowerCase().includes(q) ?? false;
        const matchBranch = item.branch.name.toLowerCase().includes(q);
        const matchCat =
          item.category?.name?.toLowerCase().includes(q) ?? false;
        if (!matchName && !matchDesc && !matchBranch && !matchCat) return false;
      }
      return true;
    });
  }, [items, searchQuery, categoryFilter]);

  const openAddItem = () => {
    setEditingItem(null);
    setFormBranchId(branchFilter || branches[0]?.id || '');
    setFormCategoryName('');
    setIsAddingInlineCategory(false);
    setInlineCategoryInput('');
    setFormName('');
    setFormDesc('');
    setFormPrice('');
    setFormImageUrl('');
    setFormIsVeg(true);
    setError(null);
    setShowItemModal(true);
  };

  const openEditItem = (item: MenuItem) => {
    setEditingItem(item);
    setFormBranchId(item.branch.id);
    setFormCategoryName(item.category?.name ?? '');
    setIsAddingInlineCategory(false);
    setInlineCategoryInput('');
    setFormName(item.name);
    setFormDesc(item.description ?? '');
    setFormPrice(String(item.price));
    setFormImageUrl(item.imageUrl ?? '');
    setFormIsVeg(item.isVeg);
    setError(null);
    setShowItemModal(true);
  };

  const handleCreateInlineCategory = async () => {
    const trimmed = inlineCategoryInput.trim();
    if (!trimmed || !formBranchId) return;
    if (trimmed.length < 2) {
      setError('Category name must be at least 2 characters.');
      return;
    }
    setCreatingInlineCat(true);
    setError(null);
    try {
      const res = await apiFetch<{ category: CategoryRecord }>(
        '/api/admin/categories',
        {
          method: 'POST',
          body: JSON.stringify({
            branchId: formBranchId,
            name: trimmed,
          }),
        }
      );
      setCategories((prev) => {
        const exists = prev.some((c) => c.id === res.category.id);
        return exists ? prev : [...prev, res.category];
      });
      setFormCategoryName(res.category.name);
      setInlineCategoryInput('');
      setIsAddingInlineCategory(false);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to add category');
    } finally {
      setCreatingInlineCat(false);
    }
  };

  const handleSaveItem = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      const effectiveCategory = isAddingInlineCategory
        ? inlineCategoryInput.trim() || formCategoryName.trim()
        : formCategoryName.trim();

      const payload = {
        branchId: formBranchId,
        categoryName: effectiveCategory || null,
        name: formName.trim(),
        description: formDesc.trim() || null,
        price: Number(formPrice),
        imageUrl: formImageUrl.trim() || null,
        isVeg: formIsVeg,
      };
      if (editingItem) {
        await apiFetch(`/api/admin/menu/${editingItem.id}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
      } else {
        await apiFetch('/api/admin/menu', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
      }
      setShowItemModal(false);
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to save item');
    } finally {
      setSaving(false);
    }
  };

  const openManageCategories = () => {
    setCatModalBranchId(branchFilter || branches[0]?.id || '');
    setNewCatName('');
    setEditingCatId(null);
    setEditingCatName('');
    setError(null);
    setShowCategoriesModal(true);
  };

  const handleAddCategoryForHotel = async (nameOverride?: string) => {
    const trimmed = (nameOverride ?? newCatName).trim();
    if (!trimmed || !catModalBranchId || addingCat) return;
    setAddingCat(true);
    setError(null);
    try {
      await apiFetch('/api/admin/categories', {
        method: 'POST',
        body: JSON.stringify({
          branchId: catModalBranchId,
          name: trimmed,
        }),
      });
      if (!nameOverride) setNewCatName('');
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to create category');
    } finally {
      setAddingCat(false);
    }
  };

  const handleRenameCategory = async (cat: CategoryRecord) => {
    const trimmed = editingCatName.trim();
    if (!trimmed || trimmed === cat.name) {
      setEditingCatId(null);
      return;
    }
    setBusyCatId(cat.id);
    setError(null);
    try {
      await apiFetch(`/api/admin/categories/${cat.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ name: trimmed }),
      });
      setEditingCatId(null);
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to rename category');
    } finally {
      setBusyCatId(null);
    }
  };

  const handleDeleteCategory = async (cat: CategoryRecord) => {
    const itemCount = cat._count?.menuItems ?? 0;
    const confirmed =
      itemCount > 0
        ? confirm(
            `Delete category "${cat.name}"? Its ${itemCount} dish(es) will stay on the menu and switch to Auto-detect.`
          )
        : confirm(`Delete category "${cat.name}"?`);
    if (!confirmed) return;

    setBusyCatId(cat.id);
    setError(null);
    try {
      await apiFetch(
        `/api/admin/categories/${cat.id}${itemCount > 0 ? '?unlinkItems=true' : ''}`,
        { method: 'DELETE' }
      );
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to delete category');
    } finally {
      setBusyCatId(null);
    }
  };

  const toggleItemAvailability = async (item: MenuItem) => {
    await apiFetch(`/api/admin/menu/${item.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ isAvailable: !item.isAvailable }),
    });
    await loadAll();
  };

  const handleDeleteItem = async (item: MenuItem) => {
    if (!confirm(`Delete "${item.name}" from ${item.branch.name}?`)) return;
    try {
      await apiFetch(`/api/admin/menu/${item.id}`, { method: 'DELETE' });
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to delete item');
    }
  };

  const activeFormBranchName =
    branches.find((b) => b.id === formBranchId)?.name ?? 'Selected Hotel';

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">
            Food &amp; Menu Management
          </h1>
          <p className="text-sm text-slate-500">
            Manage branch-wise food items, hotel-specific categories, pricing,
            and live stock availability.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2.5">
          <button
            type="button"
            onClick={openManageCategories}
            disabled={branches.length === 0}
            className="inline-flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2.5 text-sm font-bold text-slate-800 shadow-2xs hover:bg-slate-50 disabled:opacity-50"
          >
            <Tags className="h-4 w-4 text-amber-600" /> Manage Categories
          </button>
          <button
            type="button"
            onClick={openAddItem}
            disabled={branches.length === 0}
            className="inline-flex items-center gap-2 rounded-xl bg-amber-400 px-5 py-2.5 text-sm font-bold text-slate-900 shadow-sm hover:bg-amber-300 disabled:opacity-50"
          >
            <Plus className="h-4 w-4" /> Add Food Item
          </button>
        </div>
      </div>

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

      {/* Search, Branch Filter & Category Filter */}
      <div className="rounded-2xl border border-slate-200 bg-white shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 p-4">
          <div className="relative min-w-[220px] flex-1 max-w-md">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search dishes, categories, or hotels..."
              className="w-full rounded-xl border border-slate-200 bg-slate-50 py-2 pl-9 pr-3 text-sm focus:border-amber-400 focus:bg-white focus:outline-none"
            />
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <div className="flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-2.5 py-1.5">
              <Store className="h-3.5 w-3.5 text-slate-400" />
              <select
                value={branchFilter}
                onChange={(e) => {
                  setLoading(true);
                  setBranchFilter(e.target.value);
                  setCategoryFilter('');
                }}
                className="bg-transparent text-xs font-semibold text-slate-700 focus:outline-none"
              >
                <option value="">All Branches</option>
                {branches.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.name}
                  </option>
                ))}
              </select>
            </div>

            <div className="flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-2.5 py-1.5">
              <Tags className="h-3.5 w-3.5 text-slate-400" />
              <select
                value={categoryFilter}
                onChange={(e) => setCategoryFilter(e.target.value)}
                className="bg-transparent text-xs font-semibold text-slate-700 focus:outline-none"
              >
                <option value="">All Categories</option>
                {filterableCategoryNames.map((cat) => (
                  <option key={cat} value={cat}>
                    {cat}
                  </option>
                ))}
                <option value="__uncategorized__">Auto-detect (No Category Set)</option>
              </select>
            </div>
          </div>
        </div>

        {/* Food Items Table */}
        <div className="overflow-x-auto">
          <table className="w-full text-left text-sm">
            <thead className="border-b border-slate-200 bg-slate-50 text-[11px] font-semibold uppercase tracking-wider text-slate-500">
              <tr>
                <th className="px-4 py-3">Food Item</th>
                <th className="px-4 py-3">Branch</th>
                <th className="px-4 py-3">Dietary</th>
                <th className="px-4 py-3">Price</th>
                <th className="px-4 py-3">Availability</th>
                <th className="px-4 py-3 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {loading ? (
                Array.from({ length: 6 }).map((_, idx) => (
                  <tr key={idx} className="animate-pulse">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        <div className="h-11 w-11 shrink-0 rounded-xl bg-slate-200" />
                        <div className="space-y-1.5">
                          <div className="h-4 w-36 rounded bg-slate-200" />
                          <div className="h-3 w-24 rounded bg-slate-100" />
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <div className="h-4 w-24 rounded bg-slate-100" />
                    </td>
                    <td className="px-4 py-3">
                      <div className="h-5 w-16 rounded-full bg-slate-100" />
                    </td>
                    <td className="px-4 py-3">
                      <div className="h-4 w-12 rounded bg-slate-200" />
                    </td>
                    <td className="px-4 py-3">
                      <div className="h-6 w-20 rounded-full bg-slate-100" />
                    </td>
                    <td className="px-4 py-3">
                      <div className="ml-auto h-7 w-16 rounded-lg bg-slate-100" />
                    </td>
                  </tr>
                ))
              ) : filteredItems.length === 0 ? (
                <tr>
                  <td colSpan={6} className="px-4 py-14 text-center">
                    <UtensilsCrossed className="mx-auto mb-2.5 h-8 w-8 text-slate-300" />
                    <p className="text-sm font-medium text-slate-600">
                      No food items found
                    </p>
                    <p className="mt-1 text-xs text-slate-400">
                      {branches.length === 0
                        ? 'Add a restaurant location under Branches first.'
                        : 'Click "+ Add Food Item" above to add your first dish.'}
                    </p>
                  </td>
                </tr>
              ) : (
                filteredItems.map((item) => (
                  <tr key={item.id} className="hover:bg-slate-50/70">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        {item.imageUrl ? (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img
                            src={item.imageUrl}
                            alt={item.name}
                            className="h-11 w-11 rounded-xl border border-slate-200 object-cover"
                          />
                        ) : (
                          <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-amber-50 text-amber-600">
                            <UtensilsCrossed className="h-4 w-4" />
                          </div>
                        )}
                        <div>
                          <div className="flex flex-wrap items-center gap-1.5">
                            <span className="font-semibold text-slate-900">
                              {item.name}
                            </span>
                            {item.category?.name && (
                              <span className="rounded-md bg-amber-50 px-1.5 py-0.5 text-[10px] font-bold text-amber-800 ring-1 ring-amber-200/80">
                                {item.category.name}
                              </span>
                            )}
                          </div>
                          {item.description && (
                            <div className="max-w-xs truncate text-xs text-slate-400">
                              {item.description}
                            </div>
                          )}
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3">
                      <span className="rounded-lg bg-slate-100 px-2.5 py-1 text-xs font-medium text-slate-700">
                        {item.branch.name}
                      </span>
                    </td>
                    <td className="px-4 py-3">
                      <span
                        className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          item.isVeg
                            ? 'bg-emerald-50 text-emerald-700'
                            : 'bg-red-50 text-red-700'
                        }`}
                      >
                        <span
                          className={`h-2 w-2 rounded-full ${
                            item.isVeg ? 'bg-emerald-600' : 'bg-red-600'
                          }`}
                        />
                        {item.isVeg ? 'Veg' : 'Non-Veg'}
                      </span>
                    </td>
                    <td className="px-4 py-3 font-semibold text-slate-900">
                      ₹{item.price}
                    </td>
                    <td className="px-4 py-3">
                      <button
                        onClick={() => toggleItemAvailability(item)}
                        className={`rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          item.isAvailable
                            ? 'bg-emerald-100 text-emerald-700 hover:bg-emerald-200'
                            : 'bg-slate-200 text-slate-600 hover:bg-slate-300'
                        }`}
                      >
                        {item.isAvailable ? 'In Stock' : 'Out of Stock'}
                      </button>
                    </td>
                    <td className="px-4 py-3 text-right">
                      <div className="inline-flex items-center gap-1.5">
                        <button
                          onClick={() => openEditItem(item)}
                          className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-xs font-semibold text-slate-700 hover:bg-slate-50"
                        >
                          <Pencil className="h-3 w-3" /> Edit
                        </button>
                        <button
                          onClick={() => handleDeleteItem(item)}
                          className="inline-flex items-center gap-1 rounded-lg border border-red-200 bg-white px-2.5 py-1 text-xs font-semibold text-red-600 hover:bg-red-50"
                        >
                          <Trash2 className="h-3 w-3" /> Delete
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Add / Edit Food Item Modal */}
      {showItemModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-2xl bg-white p-6 shadow-xl">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-bold text-slate-900">
                {editingItem ? 'Edit Food Item' : 'Add Food Item'}
              </h2>
              <button
                onClick={() => setShowItemModal(false)}
                className="rounded-lg p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-600"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleSaveItem} className="space-y-4">
              <div>
                <label className="mb-1 block text-xs font-semibold text-slate-600">
                  Restaurant Branch *
                </label>
                <select
                  required
                  value={formBranchId}
                  onChange={(e) => {
                    setFormBranchId(e.target.value);
                    setIsAddingInlineCategory(false);
                    setInlineCategoryInput('');
                  }}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm"
                >
                  {branches.map((b) => (
                    <option key={b.id} value={b.id}>
                      {b.name}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-slate-600">
                  Dish Name *
                </label>
                <input
                  type="text"
                  required
                  value={formName}
                  onChange={(e) => setFormName(e.target.value)}
                  placeholder="e.g. Chicken Club Sandwich"
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>

              <div>
                <div className="mb-1 flex items-center justify-between">
                  <label className="block text-xs font-semibold text-slate-600">
                    Category ({activeFormBranchName})
                  </label>
                  {!isAddingInlineCategory ? (
                    <button
                      type="button"
                      onClick={() => {
                        setIsAddingInlineCategory(true);
                        setInlineCategoryInput('');
                      }}
                      className="inline-flex items-center gap-1 rounded-md bg-amber-50 px-2 py-0.5 text-[11px] font-bold text-amber-800 ring-1 ring-amber-200 hover:bg-amber-100"
                    >
                      <Plus className="h-3 w-3" /> Add Custom Category
                    </button>
                  ) : (
                    <button
                      type="button"
                      onClick={() => {
                        setIsAddingInlineCategory(false);
                        setInlineCategoryInput('');
                      }}
                      className="text-[11px] font-semibold text-slate-500 hover:text-slate-700"
                    >
                      Choose existing
                    </button>
                  )}
                </div>

                {!isAddingInlineCategory ? (
                  <select
                    value={formCategoryName}
                    onChange={(e) => {
                      if (e.target.value === '__ADD_CUSTOM__') {
                        setIsAddingInlineCategory(true);
                        setInlineCategoryInput('');
                      } else {
                        setFormCategoryName(e.target.value);
                      }
                    }}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm"
                  >
                    <option value="">Auto-detect from dish name</option>
                    {formBranchSavedCategories.length > 0 && (
                      <optgroup label={`${activeFormBranchName} Categories`}>
                        {formBranchSavedCategories.map((cat) => (
                          <option key={`saved-${cat}`} value={cat}>
                            {cat}
                          </option>
                        ))}
                      </optgroup>
                    )}
                    {formBranchSuggestions.length > 0 && (
                      <optgroup label="Quick Suggestions">
                        {formBranchSuggestions.map((cat) => (
                          <option key={`sug-${cat}`} value={cat}>
                            {cat}
                          </option>
                        ))}
                      </optgroup>
                    )}
                    <option value="__ADD_CUSTOM__">
                      + Add New Custom Category...
                    </option>
                  </select>
                ) : (
                  <div className="rounded-xl border border-amber-300 bg-amber-50/50 p-2.5">
                    <div className="flex items-center gap-2">
                      <input
                        type="text"
                        autoFocus
                        value={inlineCategoryInput}
                        onChange={(e) => setInlineCategoryInput(e.target.value)}
                        onKeyDown={(e) => {
                          if (e.key === 'Enter') {
                            e.preventDefault();
                            void handleCreateInlineCategory();
                          }
                        }}
                        placeholder="e.g. Sea food, Sweets, Sandwich, Shawarma..."
                        className="min-w-0 flex-1 rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-sm focus:border-amber-400 focus:outline-none"
                      />
                      <button
                        type="button"
                        disabled={
                          creatingInlineCat || inlineCategoryInput.trim().length < 2
                        }
                        onClick={handleCreateInlineCategory}
                        className="inline-flex shrink-0 items-center gap-1 rounded-lg bg-amber-400 px-3 py-1.5 text-xs font-bold text-slate-900 hover:bg-amber-300 disabled:opacity-50"
                      >
                        {creatingInlineCat ? (
                          <Loader2 className="h-3.5 w-3.5 animate-spin" />
                        ) : (
                          <Plus className="h-3.5 w-3.5" />
                        )}
                        Add
                      </button>
                    </div>
                    <p className="mt-1.5 text-[11px] text-slate-500">
                      Creates this category specifically for{' '}
                      <span className="font-semibold text-slate-700">
                        {activeFormBranchName}
                      </span>
                      .
                    </p>
                  </div>
                )}
              </div>

              <div>
                <label className="mb-1 block text-xs font-semibold text-slate-600">
                  Description
                </label>
                <textarea
                  rows={2}
                  value={formDesc}
                  onChange={(e) => setFormDesc(e.target.value)}
                  placeholder="Short description of ingredients or portion size"
                  className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-slate-600">
                    Price (₹) *
                  </label>
                  <input
                    type="number"
                    min="1"
                    required
                    value={formPrice}
                    onChange={(e) => setFormPrice(e.target.value)}
                    placeholder="e.g. 220"
                    className="w-full rounded-xl border border-slate-300 px-3 py-2 text-sm"
                  />
                </div>
                <div className="flex items-end pb-2">
                  <label className="flex cursor-pointer items-center gap-2 text-sm font-medium text-slate-700">
                    <input
                      type="checkbox"
                      checked={formIsVeg}
                      onChange={(e) => setFormIsVeg(e.target.checked)}
                      className="h-4 w-4 accent-emerald-600"
                    />
                    Vegetarian Dish
                  </label>
                </div>
              </div>
              <ImageUploader
                label="Food Photo (Cloudinary)"
                folder="eatsquad/menu"
                value={formImageUrl}
                onChange={setFormImageUrl}
              />
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setShowItemModal(false)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-amber-400 px-4 py-2 text-sm font-bold text-slate-900 hover:bg-amber-300 disabled:opacity-50"
                >
                  {saving ? 'Saving...' : 'Save Item'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Manage Hotel-Specific Categories Modal */}
      {showCategoriesModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-2xl bg-white p-6 shadow-xl">
            <div className="mb-4 flex items-start justify-between gap-3">
              <div>
                <h2 className="text-lg font-bold text-slate-900">
                  Hotel Menu Categories
                </h2>
                <p className="text-xs text-slate-500">
                  Categories differ from hotel to hotel. Add, rename, or remove
                  categories for each restaurant.
                </p>
              </div>
              <button
                onClick={() => setShowCategoriesModal(false)}
                className="rounded-lg p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-600"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="space-y-4">
              <div>
                <label className="mb-1 block text-xs font-semibold text-slate-600">
                  Select Restaurant Branch
                </label>
                <select
                  value={catModalBranchId}
                  onChange={(e) => {
                    setCatModalBranchId(e.target.value);
                    setEditingCatId(null);
                  }}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm font-semibold text-slate-800"
                >
                  {branches.map((b) => (
                    <option key={b.id} value={b.id}>
                      {b.name}
                    </option>
                  ))}
                </select>
              </div>

              {/* Add New Category Bar */}
              <div className="rounded-xl border border-slate-200 bg-slate-50 p-3">
                <label className="mb-1.5 block text-xs font-semibold text-slate-700">
                  Add Custom Category
                </label>
                <div className="flex items-center gap-2">
                  <input
                    type="text"
                    value={newCatName}
                    onChange={(e) => setNewCatName(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter') {
                        e.preventDefault();
                        void handleAddCategoryForHotel();
                      }
                    }}
                    placeholder="e.g. Sea food, Sweets, Sandwich..."
                    className="min-w-0 flex-1 rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm focus:border-amber-400 focus:outline-none"
                  />
                  <button
                    type="button"
                    disabled={addingCat || newCatName.trim().length < 2}
                    onClick={() => handleAddCategoryForHotel()}
                    className="inline-flex shrink-0 items-center gap-1.5 rounded-xl bg-amber-400 px-4 py-2 text-sm font-bold text-slate-900 hover:bg-amber-300 disabled:opacity-50"
                  >
                    {addingCat ? (
                      <Loader2 className="h-4 w-4 animate-spin" />
                    ) : (
                      <Plus className="h-4 w-4" />
                    )}
                    Add
                  </button>
                </div>

                {modalQuickSuggestions.length > 0 && (
                  <div className="mt-2.5">
                    <div className="mb-1 text-[11px] font-medium text-slate-500">
                      Quick 1-tap add:
                    </div>
                    <div className="flex flex-wrap gap-1.5">
                      {modalQuickSuggestions.map((sug) => (
                        <button
                          key={sug}
                          type="button"
                          disabled={addingCat}
                          onClick={() => handleAddCategoryForHotel(sug)}
                          className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-xs font-semibold text-slate-700 hover:border-amber-300 hover:bg-amber-50 disabled:opacity-50"
                        >
                          <Plus className="h-3 w-3 text-amber-600" />
                          {sug}
                        </button>
                      ))}
                    </div>
                  </div>
                )}
              </div>

              {/* Existing Categories for this Hotel */}
              <div>
                <div className="mb-2 flex items-center justify-between">
                  <span className="text-xs font-bold uppercase tracking-wider text-slate-500">
                    Saved Categories ({modalBranchCategories.length})
                  </span>
                </div>

                {modalBranchCategories.length === 0 ? (
                  <div className="rounded-xl border border-dashed border-slate-200 py-8 text-center text-xs text-slate-400">
                    No custom categories saved for this hotel yet. Add one above
                    or tap a quick suggestion.
                  </div>
                ) : (
                  <div className="max-h-64 divide-y divide-slate-100 overflow-y-auto rounded-xl border border-slate-200 bg-white">
                    {modalBranchCategories.map((cat) => {
                      const count = cat._count?.menuItems ?? 0;
                      const isEditing = editingCatId === cat.id;
                      const isBusy = busyCatId === cat.id;

                      return (
                        <div
                          key={cat.id}
                          className="flex items-center justify-between gap-2 px-3.5 py-2.5"
                        >
                          {isEditing ? (
                            <div className="flex flex-1 items-center gap-2">
                              <input
                                type="text"
                                autoFocus
                                value={editingCatName}
                                onChange={(e) =>
                                  setEditingCatName(e.target.value)
                                }
                                onKeyDown={(e) => {
                                  if (e.key === 'Enter') {
                                    e.preventDefault();
                                    void handleRenameCategory(cat);
                                  } else if (e.key === 'Escape') {
                                    setEditingCatId(null);
                                  }
                                }}
                                className="min-w-0 flex-1 rounded-lg border border-amber-400 px-2.5 py-1 text-sm font-semibold focus:outline-none"
                              />
                              <button
                                type="button"
                                disabled={isBusy}
                                onClick={() => handleRenameCategory(cat)}
                                className="inline-flex items-center gap-1 rounded-lg bg-emerald-600 px-2.5 py-1 text-xs font-bold text-white hover:bg-emerald-700"
                              >
                                <Check className="h-3.5 w-3.5" /> Save
                              </button>
                              <button
                                type="button"
                                onClick={() => setEditingCatId(null)}
                                className="rounded-lg border border-slate-200 px-2 py-1 text-xs font-semibold text-slate-600 hover:bg-slate-50"
                              >
                                Cancel
                              </button>
                            </div>
                          ) : (
                            <>
                              <div className="flex min-w-0 items-center gap-2">
                                <span className="truncate text-sm font-bold text-slate-900">
                                  {cat.name}
                                </span>
                                <span className="shrink-0 rounded-full bg-slate-100 px-2 py-0.5 text-[11px] font-semibold text-slate-600">
                                  {count} {count === 1 ? 'item' : 'items'}
                                </span>
                              </div>
                              <div className="flex shrink-0 items-center gap-1">
                                <button
                                  type="button"
                                  disabled={isBusy}
                                  onClick={() => {
                                    setEditingCatId(cat.id);
                                    setEditingCatName(cat.name);
                                  }}
                                  className="rounded-lg border border-slate-200 p-1.5 text-slate-600 hover:bg-slate-50"
                                  title="Rename category"
                                >
                                  <Pencil className="h-3.5 w-3.5" />
                                </button>
                                <button
                                  type="button"
                                  disabled={isBusy}
                                  onClick={() => handleDeleteCategory(cat)}
                                  className="rounded-lg border border-red-200 p-1.5 text-red-600 hover:bg-red-50"
                                  title="Delete category"
                                >
                                  {isBusy ? (
                                    <Loader2 className="h-3.5 w-3.5 animate-spin" />
                                  ) : (
                                    <Trash2 className="h-3.5 w-3.5" />
                                  )}
                                </button>
                              </div>
                            </>
                          )}
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>

              <div className="flex justify-end pt-2">
                <button
                  type="button"
                  onClick={() => setShowCategoriesModal(false)}
                  className="rounded-xl bg-slate-900 px-5 py-2 text-sm font-bold text-white hover:bg-slate-800"
                >
                  Done
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
