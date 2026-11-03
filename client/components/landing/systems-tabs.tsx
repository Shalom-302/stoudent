'use client';

import Link from 'next/link';
import * as React from 'react';

import { SYSTEMS } from '@/lib/community';
import { cn } from '@/lib/utils';

/**
 * "Pour qui ?": one tab per training system (BTS, LMD, ingénieur, prépa), so a
 * visitor finds their own world without the page reading as a BTS-only site.
 */
export function SystemsTabs() {
  const [active, setActive] = React.useState<string>(SYSTEMS[0].id);
  const system = SYSTEMS.find((s) => s.id === active) ?? SYSTEMS[0];

  return (
    <div className="mt-10">
      <div role="tablist" aria-label="Systèmes de formation" className="flex flex-wrap gap-2">
        {SYSTEMS.map((s) => (
          <button
            key={s.id}
            type="button"
            role="tab"
            id={`system-tab-${s.id}`}
            aria-selected={active === s.id}
            aria-controls={`system-panel-${s.id}`}
            onClick={() => setActive(s.id)}
            className={cn(
              'rounded-full border px-5 py-2.5 text-sm font-semibold transition',
              active === s.id ? 'border-ink-900 bg-ink-900 text-white' : 'border-ink-200 hover:border-ink-900',
            )}
          >
            {s.label}
          </button>
        ))}
      </div>

      <div role="tabpanel" id={`system-panel-${system.id}`} aria-labelledby={`system-tab-${system.id}`}>
        <p className="mt-5 text-ink-500">{system.blurb}</p>
        <p className="mt-1 text-sm text-ink-400">Niveaux : {system.levels.join(', ')}</p>
        {system.groups.map((group) => (
          <div key={group.title} className="mt-8">
            <p className="text-xs font-semibold uppercase tracking-widest text-ink-400">{group.title}</p>
            <div className="mt-3 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
              {group.items.map((item) => (
                <Link
                  key={item.code ?? item.name}
                  href={`/questions?filiere=${encodeURIComponent(item.code ?? item.name)}`}
                  className="filiere-chip group rounded-2xl border border-ink-200 p-4 transition hover:border-ink-900"
                >
                  {item.code ? (
                    <>
                      <span className="font-display text-lg font-semibold">{item.code}</span>
                      <span className="mt-1 block text-sm text-ink-500 group-hover:text-ink-900">{item.name}</span>
                    </>
                  ) : (
                    <span className="font-display font-semibold leading-snug">{item.name}</span>
                  )}
                </Link>
              ))}
            </div>
          </div>
        ))}
      </div>

      <p className="mt-6 text-sm text-ink-500">
        Votre filière n’y est pas ? Choisissez « Autre » à l’inscription et indiquez-la : elle
        rejoint la liste.
      </p>
    </div>
  );
}
