'use client';

import React, { useEffect, useState } from 'react';
import { apiFetch } from '@/lib/client-api';
import { KpiCardSkeleton } from '@/components/Skeleton';

interface BranchReport {
  daily: { orders: number; revenue: number };
  monthly: { orders: number; revenue: number };
  cod: {
    pendingAmount: number;
    pendingCount: number;
    collectedAmount: number;
    collectedCount: number;
  };
}

export default function BranchReportsPage() {
  const [report, setReport] = useState<BranchReport | null>(null);

  useEffect(() => {
    apiFetch<BranchReport>('/api/branch/reports').then(setReport).catch(console.error);
  }, []);

  return (
    <div className="space-y-6">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">Branch Sales &amp; COD Reports</h1>
          <p className="text-sm text-slate-500">Your branch&apos;s daily sales, monthly sales, and cash-on-delivery reconciliation.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">Today&apos;s Sales</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-slate-900 sm:text-2xl">₹{report.daily.revenue.toLocaleString('en-IN')}</div>
                <div className="text-xs text-slate-400">{report.daily.orders} delivered</div>
              </>
            ) : (
              <KpiCardSkeleton withSubtext />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-slate-500">Monthly Sales</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-slate-900 sm:text-2xl">₹{report.monthly.revenue.toLocaleString('en-IN')}</div>
                <div className="text-xs text-slate-400">{report.monthly.orders} delivered</div>
              </>
            ) : (
              <KpiCardSkeleton withSubtext />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-amber-600">COD Pending</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-amber-700 sm:text-2xl">₹{report.cod.pendingAmount.toLocaleString('en-IN')}</div>
                <div className="text-xs text-slate-400">{report.cod.pendingCount} orders</div>
              </>
            ) : (
              <KpiCardSkeleton withSubtext />
            )}
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
            <div className="text-[11px] font-bold uppercase tracking-wider text-emerald-600">COD Collected</div>
            {report ? (
              <>
                <div className="mt-2 truncate text-xl font-extrabold text-emerald-700 sm:text-2xl">₹{report.cod.collectedAmount.toLocaleString('en-IN')}</div>
                <div className="text-xs text-slate-400">{report.cod.collectedCount} orders</div>
              </>
            ) : (
              <KpiCardSkeleton withSubtext />
            )}
          </div>
        </div>
      </div>
  );
}
