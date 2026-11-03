'use client';

import { ArrowRight } from 'lucide-react';
import Link from 'next/link';
import * as React from 'react';

import { cn } from '@/lib/utils';

/**
 * What a student finds on STOODENT, whatever their system: one tab per system
 * (BTS, université, ingénieur, prépa), its matières, and typical questions.
 * Illustrative examples, labelled as such on the page.
 */
const EXAMPLES = [
  {
    code: 'BTS',
    name: 'BTS : RIT, IDA, FCGE et les 30 autres filières',
    subjects: [
      {
        name: 'Réseaux & télécoms · RIT',
        questions: [
          'Pourquoi faut-il fe > 2·fmax pour échantillonner sans repliement ?',
          'À quoi sert le HLR par rapport au VLR dans un réseau GSM ?',
        ],
      },
      {
        name: 'Programmation · IDA',
        questions: [
          'Comment passer du MCD au MLD avec une association n,n ?',
          'Quelle requête SQL pour compter les commandes par client ?',
        ],
      },
      {
        name: 'Comptabilité · FCGE',
        questions: [
          'Comment enregistrer au journal l’achat d’un véhicule de société ?',
          'Comment retrouver le HT d’une facture de 590 000 F TTC ?',
        ],
      },
    ],
  },
  {
    code: 'Université',
    name: 'Licence, Master, Doctorat : droit, économie, sciences, lettres…',
    subjects: [
      {
        name: 'Droit civil',
        questions: [
          'Quelle différence entre une nullité absolue et une nullité relative ?',
          'Comment rédiger le plan d’un commentaire d’arrêt ?',
        ],
      },
      {
        name: 'Sciences économiques',
        questions: [
          'Comment interpréter une élasticité-prix égale à −2 ?',
          'Quelle différence entre le PIB nominal et le PIB réel ?',
        ],
      },
      {
        name: 'Mathématiques · L1',
        questions: [
          'Comment montrer qu’une suite croissante et majorée converge ?',
          'Quand utiliser une intégration par parties ?',
        ],
      },
    ],
  },
  {
    code: 'Ingénieur',
    name: 'Grandes écoles et cycles ingénieur : génie civil, électronique, énergie…',
    subjects: [
      {
        name: 'Résistance des matériaux',
        questions: [
          'Comment tracer le diagramme du moment fléchissant d’une poutre sur deux appuis ?',
          'Que représente le module d’Young d’un acier ?',
        ],
      },
      {
        name: 'Électronique',
        questions: [
          'Pourquoi un amplificateur opérationnel idéal a-t-il V+ = V− ?',
          'Comment calculer la fréquence de coupure d’un filtre RC ?',
        ],
      },
      {
        name: 'Thermodynamique',
        questions: [
          'Quelle différence entre une transformation isotherme et adiabatique ?',
          'Comment calculer le rendement d’un cycle de Carnot ?',
        ],
      },
    ],
  },
  {
    code: 'Prépa',
    name: 'Classes préparatoires : MPSI, PCSI, BCPST, ECG…',
    subjects: [
      {
        name: 'Analyse',
        questions: [
          'Comment trouver un équivalent de ln(1 + x) en 0 ?',
          'Quand peut-on intervertir limite et intégrale ?',
        ],
      },
      {
        name: 'Mécanique',
        questions: [
          'Pourquoi la période d’un pendule simple ne dépend pas de sa masse ?',
          'Comment appliquer le théorème du moment cinétique ?',
        ],
      },
      {
        name: 'Chimie',
        questions: [
          'Comment équilibrer une réaction d’oxydoréduction en milieu acide ?',
          'Que dit la loi de Le Chatelier sur un équilibre chauffé ?',
        ],
      },
    ],
  },
] as const;

export function ExampleQuestions() {
  const [active, setActive] = React.useState(0);
  const filiere = EXAMPLES[active];

  return (
    <section id="exemples" className="examples mx-auto max-w-6xl scroll-mt-24 px-4 py-24 sm:px-8">
      <div className="reveal max-w-2xl">
        <p className="text-sm font-semibold uppercase tracking-widest text-ink-400">Exemples</p>
        <h2 className="mt-3 font-display text-4xl font-semibold sm:text-5xl">
          Voici le genre de questions que vous trouverez sur STOODENT.
        </h2>
        <p className="mt-4 text-lg text-ink-500">
          Chaque système a ses matières. Choisissez le vôtre.
        </p>
      </div>

      <div className="reveal mt-10">
        <div role="tablist" aria-label="Systèmes de formation" className="flex flex-wrap gap-2">
          {EXAMPLES.map((f, i) => (
            <button
              key={f.code}
              role="tab"
              id={`tab-${f.code}`}
              aria-selected={active === i}
              aria-controls={`panel-${f.code}`}
              onClick={() => setActive(i)}
              className={cn(
                'rounded-full border px-5 py-2.5 text-sm font-semibold transition',
                active === i ? 'border-ink-900 bg-ink-900 text-white' : 'border-ink-200 hover:border-ink-900',
              )}
            >
              {f.code}
            </button>
          ))}
        </div>
        <p className="mt-4 text-sm text-ink-500">{filiere.name}</p>

        <div
          role="tabpanel"
          id={`panel-${filiere.code}`}
          aria-labelledby={`tab-${filiere.code}`}
          className="mt-6 grid gap-4 md:grid-cols-3"
        >
          {filiere.subjects.map((subject) => (
            <div key={subject.name} className="rounded-2xl border border-ink-200 p-5">
              <p className="text-xs font-semibold uppercase tracking-widest text-ink-400">{subject.name}</p>
              <ul className="mt-3 space-y-3">
                {subject.questions.map((q) => (
                  <li key={q} className="font-medium leading-snug text-ink-900">
                    {q}
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>

        <div className="mt-6 flex flex-wrap items-center justify-between gap-3">
          <p className="text-sm text-ink-400">
            Exemples illustratifs. Et aussi : médecine, lettres, agronomie, commerce, BTS ELT, SEI, logistique…
          </p>
          <Link
            href="/questions"
            className="inline-flex items-center gap-1.5 text-sm font-semibold underline underline-offset-4"
          >
            Voir toutes les questions <ArrowRight className="h-4 w-4" />
          </Link>
        </div>
      </div>
    </section>
  );
}
