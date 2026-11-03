/** Shared vocabulary for STOODENT: filières, levels, report reasons. */

/**
 * The 33 BTS filières, with the official codes and names of the Direction des
 * Examens et Concours (bts.mesrs-ci.net). The code is what is stored and shown
 * on posts. Members can still type a filière missing from this list.
 */
export const BTS_FILIERES = [
  { code: 'ATPA', name: 'Agriculture tropicale option production animale', family: 'industrielle' },
  { code: 'ATPV', name: 'Agriculture tropicale option production végétale', family: 'industrielle' },
  { code: 'AACV', name: 'Arts et aménagement du cadre de vie', family: 'industrielle' },
  { code: 'CV', name: 'Communication visuelle', family: 'industrielle' },
  { code: 'COS', name: 'Cosmétologie', family: 'industrielle' },
  { code: 'ELT', name: 'Électrotechnique', family: 'industrielle' },
  { code: 'GBAT', name: 'Génie civil option bâtiment', family: 'industrielle' },
  { code: 'GGT', name: 'Génie civil option géomètre topographe', family: 'industrielle' },
  { code: 'GTP', name: 'Génie civil option travaux publics', family: 'industrielle' },
  { code: 'GEE', name: 'Génie énergétique et environnement', family: 'industrielle' },
  { code: 'GERN', name: 'Gestion de l’environnement et des ressources naturelles', family: 'industrielle' },
  { code: 'HST', name: 'Hygiène et sécurité du travail', family: 'industrielle' },
  { code: 'IACC', name: 'Industries agro-alimentaires et chimiques option contrôle', family: 'industrielle' },
  { code: 'IACP', name: 'Industries agro-alimentaires et chimiques option production', family: 'industrielle' },
  { code: 'IDA', name: 'Informatique développeur d’applications', family: 'industrielle' },
  { code: 'MSP', name: 'Maintenance des systèmes de production', family: 'industrielle' },
  { code: 'MGP', name: 'Mines, géologie et pétrole', family: 'industrielle' },
  { code: '2MA', name: 'Moteur et mécanique automobile', family: 'industrielle' },
  { code: 'OPL', name: 'Optique lunetterie', family: 'industrielle' },
  { code: 'RIT', name: 'Réseaux informatiques et télécommunications', family: 'industrielle' },
  { code: 'SIP', name: 'Sécurité incendie et prévention', family: 'industrielle' },
  { code: 'SEI', name: 'Systèmes électroniques et informatiques', family: 'industrielle' },
  { code: 'URBA', name: 'Urbanisme', family: 'industrielle' },
  { code: 'AD', name: 'Assistanat de direction', family: 'tertiaire' },
  { code: 'CJPI', name: 'Carrières juridiques et professions immobilières', family: 'tertiaire' },
  { code: 'FA', name: 'Finances assurances', family: 'tertiaire' },
  { code: 'FCGE', name: 'Finances comptabilité et gestion des entreprises', family: 'tertiaire' },
  { code: 'GEC', name: 'Gestion commerciale', family: 'tertiaire' },
  { code: 'GCT', name: 'Gestion des collectivités territoriales', family: 'tertiaire' },
  { code: 'LOG', name: 'Logistique', family: 'tertiaire' },
  { code: 'RHC', name: 'Ressources humaines et communication', family: 'tertiaire' },
  { code: 'SIN', name: 'Sciences de l’information', family: 'tertiaire' },
  { code: 'TH', name: 'Tourisme hôtellerie', family: 'tertiaire' },
] as const;

/** Codes used before the alignment on the official list (old links still resolve). */
export const LEGACY_FILIERES: Record<string, string> = {
  FC: 'FCGE',
  GC: 'GEC',
  GCB: 'GBAT',
  MMA: '2MA',
  CJ: 'CJPI',
  SDI: 'SIN',
};

export const FILIERES: string[] = BTS_FILIERES.map((f) => f.code);

/** "IDA" -> "IDA · Informatique Développeur d’Application" (unknown codes as-is). */
export function filiereLabel(code: string): string {
  const known = BTS_FILIERES.find((f) => f.code.toLowerCase() === code.toLowerCase());
  return known ? `${known.code} · ${known.name}` : code;
}

/** Library documents that apply to every filière (français, anglais, maths générales…). */
export const TRONC_COMMUN = 'Tronc commun';

/** Library shelves shared by a family of filières (the exam's FI / FT papers). */
export const FILIERE_GROUPS: Record<string, string> = {
  [TRONC_COMMUN]: 'Français, anglais, maths… communs à toutes les filières',
  FI: 'Filières industrielles : épreuves communes (maths, économie, gestion…)',
  FT: 'Filières tertiaires : épreuves communes',
};

/** The library's document types, in the order the filters show them. */
export const RESOURCE_KINDS = [
  { value: 'sujet', label: 'Sujet', plural: 'Sujets d’examen' },
  { value: 'corrige', label: 'Corrigé', plural: 'Corrigés' },
  { value: 'cours', label: 'Cours', plural: 'Cours' },
  { value: 'td', label: 'TD', plural: 'TD et exercices' },
  { value: 'autre', label: 'Document', plural: 'Autres' },
] as const;

export function kindLabel(kind: string): string {
  return RESOURCE_KINDS.find((k) => k.value === kind)?.label ?? 'Document';
}

/** Where members send data requests (privacy page). */
export const PRIVACY_CONTACT = 'contact@kortexdigital.net';

/**
 * The training systems STOODENT is open to. Each one is its own tab on the
 * landing page and drives the filière / level lists at sign-up. Lists are
 * examples, never closed: any member can type a value missing from them.
 * No establishment is named here on purpose: STOODENT has no partnership with
 * any school, and the site must not suggest one.
 */
export type StudySystem = {
  id: 'bts' | 'lmd' | 'ingenieur' | 'prepa';
  label: string;
  /** One line under the tab: who it is for. */
  blurb: string;
  levels: string[];
  /** What the sign-up field is called for this system. */
  pick: string;
  groups: { title: string; items: { code?: string; name: string }[] }[];
};

export const SYSTEMS: StudySystem[] = [
  {
    id: 'bts',
    label: 'BTS',
    blurb: 'Les 33 filières officielles du BTS, industrielles et tertiaires.',
    levels: ['BTS 1', 'BTS 2'],
    pick: 'Filière',
    groups: [
      { title: 'Filières industrielles', items: BTS_FILIERES.filter((f) => f.family === 'industrielle').map((f) => ({ code: f.code, name: f.name })) },
      { title: 'Filières tertiaires', items: BTS_FILIERES.filter((f) => f.family === 'tertiaire').map((f) => ({ code: f.code, name: f.name })) },
    ],
  },
  {
    id: 'lmd',
    label: 'Université · LMD',
    blurb: 'Licence, Master et Doctorat, dans les universités publiques et privées.',
    levels: ['Licence 1', 'Licence 2', 'Licence 3', 'Master 1', 'Master 2', 'Doctorat'],
    pick: 'UFR ou filière',
    groups: [
      {
        title: 'Domaines et UFR',
        items: [
          { name: 'Biosciences' },
          { name: 'Criminologie' },
          { name: 'Information, communication et arts' },
          { name: 'Langues, littératures et civilisations' },
          { name: 'Mathématiques et informatique' },
          { name: 'Odonto-stomatologie' },
          { name: 'Sciences de l’homme et de la société' },
          { name: 'Sciences de la Terre et des ressources minières' },
          { name: 'Sciences des structures de la matière et technologie' },
          { name: 'Sciences économiques et gestion' },
          { name: 'Sciences juridiques et administratives' },
          { name: 'Sciences médicales' },
          { name: 'Sciences pharmaceutiques' },
        ],
      },
    ],
  },
  {
    id: 'ingenieur',
    label: 'Grandes écoles · Ingénieur',
    blurb: 'Cycles ingénieur, techniciens supérieurs et écoles spécialisées.',
    levels: ['Cycle préparatoire', 'Ingénieur 1', 'Ingénieur 2', 'Ingénieur 3', 'Technicien supérieur', 'Master'],
    pick: 'Spécialité',
    groups: [
      {
        title: 'Spécialités',
        items: [
          { name: 'Industrie, électricité et électronique' },
          { name: 'Informatique et télécommunications' },
          { name: 'Génie civil et travaux publics' },
          { name: 'Mines et géologie' },
          { name: 'Chimie, pétrole et énergie' },
          { name: 'Agronomie et agroalimentaire' },
          { name: 'Commerce, management et finance' },
          { name: 'Aéronautique' },
        ],
      },
    ],
  },
  {
    id: 'prepa',
    label: 'Classes prépa',
    blurb: 'Les classes préparatoires aux grandes écoles et leurs concours.',
    levels: ['Prépa 1re année', 'Prépa 2e année'],
    pick: 'Filière de prépa',
    groups: [
      {
        title: 'Filières',
        items: [
          { code: 'MPSI–MP', name: 'Maths, physique, sciences de l’ingénieur' },
          { code: 'MP2I–MPI', name: 'Maths, physique, informatique' },
          { code: 'PCSI–PC–PSI', name: 'Physique, chimie, sciences de l’ingénieur' },
          { code: 'BCPST', name: 'Biologie, chimie, physique, sciences de la Terre' },
          { code: 'ECG', name: 'Filière commerciale' },
          { code: 'LSA', name: 'Filière littéraire scientifique' },
        ],
      },
    ],
  },
];

/** Every level, all systems together. */
export const LEVELS = [...new Set(SYSTEMS.flatMap((s) => s.levels))];

/** Every known filière / UFR / école, for free-text suggestions (profile). */
export const FILIERE_SUGGESTIONS = SYSTEMS.flatMap((s) =>
  s.groups.flatMap((g) => g.items.map((i) => ({ value: i.code ?? i.name, label: i.name }))),
);

export const REPORT_REASONS = [
  { value: 'spam', label: 'Spam ou publicité' },
  { value: 'offensive', label: 'Propos offensants' },
  { value: 'off_topic', label: 'Hors sujet' },
  { value: 'plagiarism', label: 'Copie sans attribution' },
  { value: 'copyright', label: 'Je suis l’auteur, retirez-le' },
  { value: 'broken_link', label: 'Lien cassé' },
  { value: 'other', label: 'Autre' },
] as const;

const UNITS: [Intl.RelativeTimeFormatUnit, number][] = [
  ['year', 365 * 24 * 3600],
  ['month', 30 * 24 * 3600],
  ['week', 7 * 24 * 3600],
  ['day', 24 * 3600],
  ['hour', 3600],
  ['minute', 60],
];

const rtf = new Intl.RelativeTimeFormat('fr', { numeric: 'auto' });

/** "il y a 3 heures" */
export function timeAgo(iso: string): string {
  const seconds = (new Date(iso).getTime() - Date.now()) / 1000;
  for (const [unit, size] of UNITS) {
    if (Math.abs(seconds) >= size) return rtf.format(Math.round(seconds / size), unit);
  }
  return 'à l’instant';
}

const norm = (value: string) => value.trim().toLowerCase();

/**
 * The training system a member belongs to, from their filière (or, failing
 * that, their level). Undefined for a free-text filière we cannot place.
 */
export function systemOf(filiere?: string | null, level?: string | null): StudySystem | undefined {
  if (filiere) {
    const f = norm(LEGACY_FILIERES[filiere.toUpperCase()] ?? filiere);
    const found = SYSTEMS.find((s) => s.groups.some((g) => g.items.some((i) => norm(i.code ?? i.name) === f || norm(i.name) === f)));
    if (found) return found;
  }
  if (level) return SYSTEMS.find((s) => s.levels.some((l) => norm(l) === norm(level)));
  return undefined;
}

/** "IDA" -> "Informatique développeur d’applications"; a UFR name stays as is. */
export function filiereName(value: string): string {
  const f = norm(LEGACY_FILIERES[value.toUpperCase()] ?? value);
  for (const s of SYSTEMS)
    for (const g of s.groups)
      for (const i of g.items) if (norm(i.code ?? i.name) === f) return i.code ? `${i.code} · ${i.name}` : i.name;
  return value;
}

/**
 * Filières the virtual lab (signals, oscilloscope, telecom field) is made for:
 * RIT only for now. Everyone can still open it by its address; the tab only
 * shows for them.
 */
const LAB_FILIERES = new Set(['RIT'].map(norm));

export function labIsFor(filiere?: string | null): boolean {
  if (!filiere) return true; // no profile yet: show it rather than hide a feature
  return LAB_FILIERES.has(norm(LEGACY_FILIERES[filiere.toUpperCase()] ?? filiere));
}
