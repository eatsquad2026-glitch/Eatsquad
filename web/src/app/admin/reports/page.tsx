'use client';

import React, { useEffect, useState } from 'react';
import { apiFetch } from '@/lib/client-api';

interface ReportData {
  daily: { orders: number; revenue: number };
  monthly: { orders: number; revenue: number };
  cod: {
    pendingAmount: number;
    pendingCount: number;
    collectedAmount: number;
    collectedCount: number;
  };
  branchBreakdown: {
    branchId: string;
    branchName: string;
    orders: number;
    revenue: number;
  }[];
}

export default function MainAdminReportsPage() {
  const [report, setReport] = useState<ReportData | null>(null);

  useEffect(() => {
    apiFetch<ReportData>('/api/admin/reports').then(setReport).catch(console.error);
  }, []);

  return (
    <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">Sales &amp; COD Reports</h1>
          <p className="text-sm text-slate-500">Daily, monthly, and cash-on-delivery collection summaries.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">Today&apos;s Sales</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-slate-900 sm:text-2xl">₹{report.daily.revenue}</div>
                <div className="text-xs text-slate-400">{report.daily.orders} orders</div>
              </>
            ) : (
              <div className="mt-2 animate-pulse space-y-2">
                <div className="h-7 w-20 rounded bg-slate-200" />
                <div className="h-3 w-14 rounded bg-slate-100" />
              </div>
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">Monthly Sales</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-slate-900 sm:text-2xl">₹{report.monthly.revenue}</div>
                <div className="text-xs text-slate-400">{report.monthly.orders} orders</div>
              </>
            ) : (
              <div className="mt-2 animate-pulse space-y-2">
                <div className="h-7 w-20 rounded bg-slate-200" />
                <div className="h-3 w-14 rounded bg-slate-100" />
              </div>
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-amber-600">COD Pending</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-amber-700 sm:text-2xl">₹{report.cod.pendingAmount}</div>
                <div className="text-xs text-slate-400">{report.cod.pendingCount} orders</div>
              </>
            ) : (
              <div className="mt-2 animate-pulse space-y-2">
                <div className="h-7 w-20 rounded bg-slate-200" />
                <div className="h-3 w-14 rounded bg-slate-100" />
              </div>
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-emerald-600">COD Collected</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-emerald-700 sm:text-2xl">₹{report.cod.collectedAmount}</div>
                <div className="text-xs text-slate-400">{report.cod.collectedCount} orders</div>
              </>
            ) : (
              <div className="mt-2 animate-pulse space-y-2">
                <div className="h-7 w-20 rounded bg-slate-200" />
                <div className="h-3 w-14 rounded bg-slate-100" />
              </div>
            )}
          </div>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <h2 className="mb-4 text-base font-bold text-slate-900">Branch-Wise Delivered Sales</h2>
          <div className="space-y-2.5">
            {!report &&
              Array.from({ length: 4 }).map((_, idx) => (
                <div
                  key={idx}
                  className="flex animate-pulse items-center justify-between rounded-lg bg-slate-50 px-4 py-3"
                >
                  <div className="h-4 w-44 rounded bg-slate-200" />
                  <div className="h-4 w-16 rounded bg-slate-200" />
                </div>
              ))}
            {report?.branchBreakdown.map((b) => (
              <div key={b.branchId} className="flex items-center justify-between rounded-lg bg-slate-50 px-4 py-3 text-sm">
                <div>
                  <span className="font-semibold text-slate-900">{b.branchName}</span>
                  <span className="ml-2 text-xs text-slate-500">({b.orders} delivered orders)</span>
                </div>
                <div className="font-bold text-slate-900">₹{b.revenue.toLocaleString('en-IN')}</div>
              </div>
            ))}
            {report && report.branchBreakdown.length === 0 && (
              <p className="text-sm text-slate-400">No delivered orders recorded yet.</p>
            )}
          </div>
        </div>
      </div>
  );
}
