import { EATSQUAD_PRIVACY_POLICY } from '@/lib/legal';

export default function PrivacyPolicyPage() {
  return (
    <main className="mx-auto max-w-3xl px-6 py-12 text-slate-800">
      <div className="mb-8">
        <div className="inline-block rounded-xl bg-black px-4 py-2.5 shadow-xs">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src="/brand/logo-horizontal.png"
            alt="Eatsquad Delivery"
            className="h-10 w-auto object-contain"
          />
        </div>
        <h1 className="mt-4 text-3xl font-bold text-slate-900">{EATSQUAD_PRIVACY_POLICY.title}</h1>
        <p className="mt-1 text-sm text-slate-500">Last updated: {EATSQUAD_PRIVACY_POLICY.lastUpdated}</p>
      </div>
      <div className="space-y-6">
        {EATSQUAD_PRIVACY_POLICY.sections.map((section) => (
          <section key={section.heading}>
            <h2 className="text-lg font-semibold text-slate-900">{section.heading}</h2>
            <p className="mt-1.5 text-sm leading-relaxed text-slate-600">{section.body}</p>
          </section>
        ))}
      </div>
    </main>
  );
}
