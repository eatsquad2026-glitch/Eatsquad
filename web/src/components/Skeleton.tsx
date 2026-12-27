import React from 'react';

export function OrderCardSkeleton() {
  return (
    <div className="animate-pulse rounded-xl border border-slate-200 bg-white p-4 shadow-2xs sm:p-5">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
        <div className="space-y-2">
          <div className="flex flex-wrap items-center gap-2">
            <div className="h-5 w-24 rounded bg-slate-200" />
            <div className="h-5 w-20 rounded-full bg-slate-100" />
            <div className="h-5 w-16 rounded-full bg-slate-100" />
          </div>
          <div className="h-4 w-56 rounded bg-slate-100" />
          <div className="h-3 w-72 max-w-full rounded bg-slate-100" />
        </div>
        <div className="flex items-center justify-between border-t border-slate-100 pt-2 sm:block sm:border-t-0 sm:pt-0 sm:text-right">
          <div className="h-6 w-16 rounded bg-slate-200 sm:ml-auto" />
          <div className="mt-1.5 h-3 w-28 rounded bg-slate-100 sm:ml-auto" />
        </div>
      </div>

      <div className="mt-3 flex flex-wrap gap-2 border-t border-slate-100 pt-3">
        <div className="flex items-center gap-2 rounded-lg border border-slate-100 bg-slate-50 py-1 pr-3 pl-1">
          <div className="h-8 w-8 rounded-md bg-slate-200" />
          <div className="h-3.5 w-28 rounded bg-slate-200" />
        </div>
        <div className="flex items-center gap-2 rounded-lg border border-slate-100 bg-slate-50 py-1 pr-3 pl-1">
          <div className="h-8 w-8 rounded-md bg-slate-200" />
          <div className="h-3.5 w-24 rounded bg-slate-200" />
        </div>
      </div>

      <div className="mt-4 flex flex-wrap items-center justify-between gap-2">
        <div className="flex gap-2">
          <div className="h-8 w-28 rounded-lg bg-slate-200" />
          <div className="h-8 w-20 rounded-lg bg-slate-100" />
        </div>
        <div className="flex w-full gap-2 sm:w-auto">
          <div className="h-8 flex-1 rounded-lg bg-slate-100 sm:w-28" />
          <div className="h-8 flex-1 rounded-lg bg-slate-200 sm:w-32" />
        </div>
      </div>
    </div>
  );
}

export function KpiCardSkeleton({ withSubtext = false }: { withSubtext?: boolean }) {
  return (
    <div className="mt-2 animate-pulse space-y-2">
      <div className="h-7 w-20 rounded-md bg-slate-200 sm:h-8" />
      {withSubtext && <div className="h-3 w-16 rounded bg-slate-100" />}
    </div>
  );
}
