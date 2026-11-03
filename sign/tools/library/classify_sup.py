"""Turn the raw fomesoutra "supérieur" listings into university / école entries.

    python -I classify_sup.py cours_sup.json sujets_sup.json ../../backend/seeder/data/library_universite.json

The filière of each entry is one of the names the client offers at sign-up
(client/lib/community.ts, SYSTEMS): an UFR for the LMD, a speciality for
the écoles d'ingénieur, a prépa filière. A member whose profile carries that
name finds the document on their own shelf. BTS folders are skipped: the BTS
library has its own catalogue (classify.py).
"""
import json
import re
import sys
import unicodedata

SEG = 'Sciences économiques et gestion'
SJA = 'Sciences juridiques et administratives'
MI = 'Mathématiques et informatique'
SSMT = 'Sciences des structures de la matière et technologie'
MED = 'Sciences médicales'
SHS = 'Sciences de l’homme et de la société'
BIO = 'Biosciences'
LLC = 'Langues, littératures et civilisations'
ING_ELEC = 'Industrie, électricité et électronique'
ING_INFO = 'Informatique et télécommunications'
ING_GC = 'Génie civil et travaux publics'
ING_COM = 'Commerce, management et finance'

# Folder (category prefix) -> (filière, matière). Longest prefix wins; a None
# matière is taken from the title keywords; a None filière skips the folder.
FOLDERS = {
    # -- cours --
    'cours-d-analyse-economique': (SEG, 'Analyse économique'),
    'cours-de-comptabilite-analytique-2eme-annee': (SEG, 'Comptabilité analytique'),
    'cours-de-comptabilite-analytique-niveau-bts': (None, None),
    'cours-de-droit-fiscal-niveau-licence': (SJA, 'Droit fiscal'),
    'cours-de-geographie-universite-alassane-ouattara': (SHS, 'Géographie'),
    'cours-de-mathematiques-superieur-licence-2': (MI, None),
    'cours-de-mathematiques-superieur-licence-2/cours-analyse-1-sup': (MI, 'Analyse'),
    'cours-de-mathematiques-superieur-licence-2/cours-l2-analyse-3-sup': (MI, 'Analyse'),
    'cours-de-mathematiques-superieur-licence-2/cours-l2-algebre-3-sup': (MI, 'Algèbre'),
    'cours-de-mathematiques-superieur-licence-2/cours-m1-algebre-1-sup': (MI, 'Algèbre'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/economie-2-1': (SEG, 'Économie générale'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/economie-generale': (SEG, 'Économie générale'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/intelligence-economique': (SEG, 'Intelligence économique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/eoe': (SEG, 'Économie des organisations'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/calcul-integral': (MI, 'Analyse'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/suites-et-fonctions': (MI, 'Analyse'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/structures-algebriques': (MI, 'Algèbre'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/elements-de-logique': (MI, 'Logique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/electronique-numerique-1': (MI, 'Électronique numérique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/initiation-a-lalgorithmique': (MI, 'Algorithmique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-1/initiation-a-linformatique': (MI, 'Informatique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/algorithmique': (MI, 'Algorithmique'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/calcul-matriciel-espace-vectoriel': (MI, 'Algèbre'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/initiation-au-langage-r': (MI, 'Programmation'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/programmation-java': (MI, 'Programmation'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/probabilites': (MI, 'Probabilités'),
    'cours-de-mathematiques-superieur-licence-2/miage/semestre-2/statistiques': (MI, 'Statistiques'),
    'cours-des-etudiants-de-linfas': (MED, None),
    'cours-des-etudiants-de-linfas/anatomie-physiologie': (MED, 'Anatomie et physiologie'),
    'cours-des-etudiants-de-linfas/gyneco-obstetrique': (MED, 'Gynécologie-obstétrique'),
    'cours-des-etudiants-de-linfas/pediatrie': (MED, 'Pédiatrie'),
    'cours-des-etudiants-de-linfas/sante-publique': (MED, 'Santé publique'),
    'cours-des-etudiants-de-linfas/soins-infirmiers': (MED, 'Soins infirmiers'),
    'cours-des-etudiants-de-linfas/infas-cours-auxiliaire-de-sante': (None, None),
    'cours-du-centre-des-metiers-de-l-electricite-cme': (ING_ELEC, None),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-d-economie': (SEG, 'Économie générale'),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-d-electronique-de-puissance': (ING_ELEC, 'Électronique de puissance'),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-d-electrotechnique': (ING_ELEC, 'Électrotechnique'),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-de-maintenance-industrielle': (ING_ELEC, 'Maintenance industrielle'),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-de-mathematiques': (ING_ELEC, 'Mathématiques'),
    'cours-du-centre-des-metiers-de-l-electricite-cme/cours-sur-l-installation-industrielle': (ING_ELEC, 'Installations industrielles'),
    'cours-ecole-superieure-de-commerce-abidjan-bouake': (ING_COM, None),
    'cours-faculte-de-sciences-eco-et-gestion-seg': (SEG, None),
    'cours-informatiques-sup': (MI, 'Informatique'),
    'cours-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit-esatic': (ING_INFO, None),
    'cours-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit-esatic/electronique-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit': (ING_INFO, 'Électronique'),
    'cours-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit-esatic/informatique-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit': (ING_INFO, 'Informatique'),
    'cours-licence-systemes-et-reseaux-informatiques-et-telecommunications-srit-esatic/mathematiques-compil-de-cours-et-videos-niveau-superieur': (ING_INFO, 'Mathématiques'),
    'cours-systeme-informatique-et-genie-logiciel-sigl-esatic/analyse-numerique': (ING_INFO, 'Analyse numérique'),
    'cours-systeme-informatique-et-genie-logiciel-sigl-esatic/optimisation-lineaire': (ING_INFO, 'Optimisation'),
    'cours-systeme-informatique-et-genie-logiciel-sigl-esatic/probabilite-et-statistique': (ING_INFO, 'Probabilités et statistiques'),
    'cours-systeme-informatique-et-genie-logiciel-sigl-esatic/reseaux': (ING_INFO, 'Réseaux'),
    'cours-systeme-informatique-et-genie-logiciel-sigl-esatic/structure-des-donnees-et-langage-c': (ING_INFO, 'Programmation'),
    'ecole-preparatoire-aux-sciences-de-la-sante': (MED, None),
    'economie-generale-2eme-annee-ecole-preparatoire-commerciale-inp-hb': ('ECG', 'Économie générale'),
    'ingenierur-genie-civil': (ING_GC, None),
    'institut-national-polytechnique-houphouet-boigny-de-yamoussoukro/automatique-1': (ING_ELEC, 'Automatique'),
    'licence-1-de-physique-chimie-universite-fhb-de-cocody': (SSMT, None),
    'licence-1-de-physique-chimie-universite-fhb-de-cocody/mecanique-du-point-1': (SSMT, 'Mécanique du point'),
    # -- sujets --
    'licence-professionnelle': (SEG, None),
    'licence-professionnelle/micro-economie': (SEG, 'Microéconomie'),
    'licence-professionnelle/statistique-descriptive': (SEG, 'Statistiques'),
    'licence-professionnelle/fiscalite-1': (SEG, 'Fiscalité'),
    'licence-droit-public': (SJA, None),
    'licence-droit-public/droit-fiscal': (SJA, 'Droit fiscal'),
    'licence-droit-public/droit-international-public': (SJA, 'Droit international public'),
    'licence-droit-public/droit-administratif-des-biens': (SJA, 'Droit administratif'),
    'ecole-superieure-africaine-des-tic-esatic': (ING_INFO, None),
    'ecole-superieure-africaine-des-tic-esatic/mecanique-du-point-materiel': (ING_INFO, 'Mécanique du point'),
    'ecole-superieure-africaine-des-tic-esatic/algebre-lineaire-l1': (ING_INFO, 'Algèbre'),
    'ecole-superieure-africaine-des-tic-esatic/electronique-numerique': (ING_INFO, 'Électronique numérique'),
    'ecole-superieure-africaine-des-tic-esatic/analyse-2': (ING_INFO, 'Analyse'),
    'ecole-superieure-africaine-des-tic-esatic/reseaux-et-systemes': (ING_INFO, 'Réseaux'),
    'ecole-superieure-africaine-des-tic-esatic/probabilite-et-statistique-1': (ING_INFO, 'Probabilités et statistiques'),
    'ecole-superieure-africaine-des-tic-esatic/anglais-4': (ING_INFO, 'Anglais'),
    'ecole-superieure-africaine-des-tic-esatic/dissertation-dordre-generale': (ING_INFO, 'Culture générale'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication': (ING_INFO, 'Télécommunications'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/filtrage-analogique': (ING_INFO, 'Filtrage analogique'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/maths-du-signal': (ING_INFO, 'Mathématiques du signal'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/propagation-des-ondes': (ING_INFO, 'Propagation des ondes'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/transmission-ana-num': (ING_INFO, 'Transmission'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/reseaux-1': (ING_INFO, 'Réseaux'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/optique-ondulatoire': (ING_INFO, 'Optique'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/automatique-2': (ING_INFO, 'Automatique'),
    'ecole-superieure-africaine-des-tic-esatic/reseau-et-telecommunication/antenne': (ING_INFO, 'Antennes'),
    'universite-charles-louis-de-montesquieu': (None, None),  # by title keywords
    'sciences-economiques-et-developpement-universite-de-bouake': (SEG, None),
    'sujets-technicien-ingenierur-genie-civil': (ING_GC, None),
    'economie-14': (SEG, 'Économie générale'),
    'licence-sciences-et-technologie': (SSMT, None),
    'ecole-preparatoire-des-sciences-de-la-sante-universite-d-abobo-adjame-universite-nangui-abrogoua': (MED, None),
    'sujets-du-centre-des-metiers-de-l-electricite-cme': (ING_ELEC, None),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/automatique': (ING_ELEC, 'Automatique'),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/thermodynamique': (ING_ELEC, 'Thermodynamique'),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/etude-des-systemes-electriques': (ING_ELEC, 'Systèmes électriques'),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/sujets-de-maintenance-industrielle': (ING_ELEC, 'Maintenance industrielle'),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/sujet-du-bts-blanc': (None, None),
    'sujets-du-centre-des-metiers-de-l-electricite-cme/elt-1-g1-g2': (None, None),
    'universite-nangui-abrogoua-sfa-maths-info-pc': (MI, None),
    'universite-nangui-abrogoua-sfa-maths-info-pc/maths-sup': (MI, 'Mathématiques'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/maths-sup/prepa-mp': ('MPSI–MP', 'Mathématiques'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/licence-analyse': (MI, 'Analyse'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/licence-algebre': (MI, 'Algèbre'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/licence-geometrie': (MI, 'Géométrie'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/arithmetique': (MI, 'Arithmétique'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/methodologie': (MI, 'Méthodologie'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/licence-informatique': (MI, 'Informatique'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/economie-micro-macro': (SEG, 'Micro et macroéconomie'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/electromagnetiques': (SSMT, 'Électromagnétisme'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/mecanique-du-point': (SSMT, 'Mécanique du point'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/pc-sup': (SSMT, 'Physique'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/pc-sup/sujets-de-thermodynamiques': (SSMT, 'Thermodynamique'),
    'universite-nangui-abrogoua-sfa-maths-info-pc/pc-sup/sujets-de-mecanique': (SSMT, 'Mécanique'),
    'sujets-dinformatique-sup': (MI, 'Informatique'),
    'sciences-eco-et-gestion-seg': (SEG, None),
    'sujet-infas-td-et-compo-etudiant': (MED, None),
    'sujet-infas-td-et-compo-etudiant/infas-sujets-auxiliaire-de-sante': (None, None),
}
SKIP_PREFIXES = ('bts',)

# Title keywords -> (filière, matière), first match wins. Used for the root
# folders and to name the matière when the folder does not.
KEYWORDS = [
    (r'micro ?[ée]conom', SEG, 'Microéconomie'),
    (r'macro ?[ée]conom', SEG, 'Macroéconomie'),
    (r'comptab', SEG, 'Comptabilité'),
    (r'analyse financi|soldes interm', SEG, 'Analyse financière'),
    (r'marketing|march[ée] et son environnement|politique de produit', SEG, 'Marketing'),
    (r'statisti', SEG, 'Statistiques'),
    (r'fiscal|imp[oô]t', SEG, 'Fiscalité'),
    (r'gestion|management|finance', SEG, 'Gestion'),
    (r'[ée]conom', SEG, 'Économie générale'),
    (r'droit constitution|constitutionnel', SJA, 'Droit constitutionnel'),
    (r'droit social|droit du travail', SJA, 'Droit social'),
    (r'droit international|relations internationales', SJA, 'Droit international'),
    (r'droit administratif', SJA, 'Droit administratif'),
    (r'droit civil|obligations|contrat', SJA, 'Droit civil'),
    (r'id[ée]es politiques|science politique', SJA, 'Science politique'),
    (r'droit|juridi', SJA, 'Droit'),
    (r'g[ée]n[ée]tique', BIO, 'Génétique'),
    (r'v[ée]g[ée]tal|botani', BIO, 'Biologie végétale'),
    (r'biolog|cellul|microbio|biochim', BIO, 'Biologie'),
    (r'anatomi|physiolog', MED, 'Anatomie et physiologie'),
    (r'm[ée]decin|sant[ée]|infirmi|p[ée]diatr|obst[ée]tri|pharmac', MED, None),
    (r'chimi', SSMT, 'Chimie'),
    (r'thermo', SSMT, 'Thermodynamique'),
    (r'optique', SSMT, 'Optique'),
    (r'[ée]lectromagn', SSMT, 'Électromagnétisme'),
    (r'[ée]lectrocin[ée]ti|[ée]lectricit[ée]|circuits', SSMT, 'Électricité'),
    (r'm[ée]canique', SSMT, 'Mécanique'),
    (r'physique', SSMT, 'Physique'),
    (r'b[ée]ton|g[ée]nie civil|mat[ée]riaux de construction', ING_GC, 'Génie civil'),
    (r'probabil', MI, 'Probabilités'),
    (r'alg[èe]br|endomorph|matric|vectoriel', MI, 'Algèbre'),
    (r'analyse|int[ée]gra|suites|d[ée]riv', MI, 'Analyse'),
    (r'merise|algorithm|programm|java|python|langage c|base de donn[ée]es|sql|informati', MI, 'Informatique'),
    (r'math', MI, 'Mathématiques'),
    (r'g[ée]ograph', SHS, 'Géographie'),
    (r'histoire', SHS, 'Histoire'),
    (r'sociolog|anthropolog', SHS, 'Sociologie'),
    (r'philosoph', SHS, 'Philosophie'),
    (r'psycholog', SHS, 'Psychologie'),
    (r'anglais|english', LLC, 'Anglais'),
    (r'fran[çc]ais|litt[ée]rat|dissertation', LLC, 'Lettres'),
]

YEAR = re.compile(r'\b(19[89]\d|20[0-2]\d)\b')
NOISE = re.compile(r'\s*(?:\bby tehua\b|\bpdf\b|\(pdf\))\s*', re.I)


def fold(text: str) -> str:
    return unicodedata.normalize('NFC', text).lower()


def by_keywords(title: str):
    low = fold(title)
    for pattern, filiere, subject in KEYWORDS:
        if re.search(pattern, low):
            return filiere, subject
    return None, None


def kind_of(title: str, default: str) -> str:
    low = fold(title)
    if re.search(r'corrig', low):
        return 'corrige'
    if re.search(r'\btd\b|travaux dirig|exercice|fiche', low):
        return 'td'
    if re.search(r'sujet|examen|compo|devoir|partiel|session|concours|[ée]preuve', low):
        return 'sujet'
    return default


def folder_rule(category: str | None):
    if not category:
        return None
    best = None
    for prefix, rule in FOLDERS.items():
        if (category == prefix or category.startswith(prefix + '/')) and (best is None or len(prefix) > len(best[0])):
            best = (prefix, rule)
    return best[1] if best else None


def classify(raw: dict, default_kind: str) -> dict | None:
    category = raw.get('category')
    title = NOISE.sub(' ', raw['title']).strip(' -–') or raw['title']
    title = re.sub(r'\s{2,}', ' ', title)
    if category and category.split('/')[0].startswith(SKIP_PREFIXES):
        return None
    # BTS papers belong to the BTS catalogue; auxiliary-nurse material is not university level.
    if re.search(r'\bbts\b|b\.t\.s|auxiliaire', fold(title)):
        return None
    rule = folder_rule(category)
    kw_filiere, kw_subject = by_keywords(title)
    if rule is None or rule == (None, None):
        # Root folder or a mixed one: the title decides; a skipped folder stays skipped.
        if rule == (None, None) and category and not category.startswith('universite-charles-louis'):
            return None
        filiere, subject = kw_filiere, kw_subject
    else:
        filiere, subject = rule
        # The folder gives the filière; a title keyword of the same filière names the matière.
        if subject is None and kw_filiere == filiere:
            subject = kw_subject
    if not filiere:
        return None
    year = YEAR.search(title)
    return {
        'title': title[:300],
        'url': raw['url'],
        'filiere': filiere,
        'subject': subject,
        'chapter': None,
        'kind': kind_of(title, default_kind),
        'session_year': int(year.group(1)) if year else None,
        'source': 'fomesoutra.com',
        'original_author': None,
        'description': None,
    }


def main() -> None:
    cours_path, sujets_path, out_path = sys.argv[1:4]
    entries, seen = [], set()
    for path, default_kind in ((cours_path, 'cours'), (sujets_path, 'sujet')):
        for raw in json.load(open(path, encoding='utf-8')):
            entry = classify(raw, default_kind)
            if entry and entry['url'] not in seen:
                seen.add(entry['url'])
                entries.append(entry)
    entries.sort(key=lambda e: (e['filiere'], e['subject'] or '', e['title']))
    with open(out_path, 'w', encoding='utf-8') as f:
        json.dump(entries, f, ensure_ascii=False, indent=1)
    counts: dict[str, int] = {}
    for e in entries:
        counts[e['filiere']] = counts.get(e['filiere'], 0) + 1
    for filiere, n in sorted(counts.items(), key=lambda kv: -kv[1]):
        print(f'{n:5d}  {filiere}')
    print(f'{len(entries)} entries -> {out_path}')


if __name__ == '__main__':
    main()
