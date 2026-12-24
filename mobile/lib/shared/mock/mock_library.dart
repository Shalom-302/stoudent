import '../../core/constants/app_constants.dart';
import '../../features/library/domain/entities/library.dart';

/// Bibliothèque de démonstration : le programme des 33 filières du BTS et
/// des fiches qui renvoient vers `fomesoutra.com`.
///
/// La couverture (« 4/5 épreuves avec des documents ») est CALCULÉE à partir
/// des fiches, comme le fait le serveur : proposer, ouvrir ou filtrer reste
/// donc cohérent d'un écran à l'autre.
class MockLibrary {
  MockLibrary() {
    _seed();
  }

  static const String source =
      'programme officiel du BTS (DECO / MESRS, Côte d’Ivoire)';

  /// Fiches publiées.
  final List<Resource> resources = [];

  /// Propositions en attente de validation (invisibles dans les listes).
  final List<ResourceDraft> pending = [];

  /// Signalements envoyés : `x_id` de la fiche → motif.
  final Map<String, ReportReason> reports = {};

  int _sequence = 1;

  // --- Programme ----------------------------------------------------------

  static const _rit = [
    _EpreuveSeed('Réseaux informatiques', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Télécommunications', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Mathématiques générales', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Travaux pratiques réseaux', EpreuveNature.pratique, 3),
    _EpreuveSeed('Soutenance du rapport de stage', EpreuveNature.orale, 3),
  ];

  static const _ida = [
    _EpreuveSeed('Algorithmique et programmation', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Bases de données', EpreuveNature.ecrite, 3),
    _EpreuveSeed('Mathématiques générales', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Développement d’applications', EpreuveNature.pratique, 4),
    _EpreuveSeed('Soutenance du rapport de stage', EpreuveNature.orale, 3),
  ];

  static const _fcge = [
    _EpreuveSeed('Comptabilité générale', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Fiscalité', EpreuveNature.ecrite, 3),
    _EpreuveSeed('Mathématiques financières', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Étude de cas de gestion', EpreuveNature.pratique, 4),
    _EpreuveSeed('Soutenance du rapport de stage', EpreuveNature.orale, 3),
  ];

  /// Épreuves des autres filières industrielles (tronc commun + métier).
  static const _industrial = [
    _EpreuveSeed('Français', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Anglais', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Mathématiques générales', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Technologie professionnelle', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Travaux pratiques', EpreuveNature.pratique, 4),
    _EpreuveSeed('Soutenance du rapport de stage', EpreuveNature.orale, 3),
  ];

  /// Épreuves des autres filières tertiaires.
  static const _tertiary = [
    _EpreuveSeed('Français', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Anglais', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Économie générale', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Droit', EpreuveNature.ecrite, 2),
    _EpreuveSeed('Étude de cas professionnelle', EpreuveNature.ecrite, 4),
    _EpreuveSeed('Soutenance du rapport de stage', EpreuveNature.orale, 3),
  ];

  List<_EpreuveSeed> _epreuvesOf(Filiere filiere) {
    switch (filiere.code) {
      case 'RIT':
        return _rit;
      case 'IDA':
        return _ida;
      case 'FCGE':
        return _fcge;
      default:
        return filiere.industrial ? _industrial : _tertiary;
    }
  }

  Filiere? _find(String code) {
    final canonical = AppConstants.canonicalFiliere(code).toLowerCase();
    for (final f in AppConstants.btsFilieres) {
      if (f.code.toLowerCase() == canonical) return f;
    }
    return null;
  }

  List<Resource> _documentsOf(String code) => resources
      .where((r) => r.filiere.toLowerCase() == code.toLowerCase())
      .toList();

  static bool _same(String? a, String b) =>
      (a ?? '').trim().toLowerCase() == b.trim().toLowerCase();

  static KindCounts _count(Iterable<Resource> docs) {
    final counts = <ResourceKind, int>{};
    for (final doc in docs) {
      counts[doc.kind] = (counts[doc.kind] ?? 0) + 1;
    }
    return counts;
  }

  /// `GET /community/library/programme`.
  ProgrammeOverview overview() {
    return ProgrammeOverview(
      source: source,
      filieres: [
        for (final f in AppConstants.btsFilieres)
          () {
            final epreuves = _epreuvesOf(f);
            final docs = _documentsOf(f.code);
            return FiliereCoverage(
              code: f.code,
              name: f.name,
              family: f.industrial
                  ? ProgrammeFamily.industrielle
                  : ProgrammeFamily.tertiaire,
              documents: docs.length,
              epreuves: epreuves.length,
              epreuvesCovered: epreuves
                  .where((e) => docs.any((d) => _same(d.subject, e.name)))
                  .length,
            );
          }(),
      ],
    );
  }

  /// `GET /community/library/programme?filiere=<code>` (`null` : inconnue).
  ProgrammeFiliere? filiere(String code) {
    final f = _find(code);
    if (f == null) return null;
    final seeds = _epreuvesOf(f);
    final docs = _documentsOf(f.code);
    final others =
        docs.where((d) => !seeds.any((e) => _same(d.subject, e.name)));
    return ProgrammeFiliere(
      source: source,
      code: f.code,
      name: f.name,
      family:
          f.industrial ? ProgrammeFamily.industrielle : ProgrammeFamily.tertiaire,
      coefficients: seeds.fold(0, (sum, e) => sum + e.coefficient),
      epreuves: [
        for (final e in seeds)
          () {
            final matching = docs.where((d) => _same(d.subject, e.name));
            return Epreuve(
              name: e.name,
              nature: e.nature,
              coefficient: e.coefficient,
              total: matching.length,
              kinds: _count(matching),
            );
          }(),
      ],
      otherTotal: others.length,
      otherKinds: _count(others),
    );
  }

  /// `GET /community/resources` : filtres, tri et pagination.
  ResourcePage search(ResourceQuery query, {required int page, required int size}) {
    Iterable<Resource> result = resources;

    final code = query.filiere?.trim() ?? '';
    if (code.isNotEmpty) {
      final canonical = AppConstants.canonicalFiliere(code);
      result = result.where((r) => _same(r.filiere, canonical));
      if (query.other) {
        final f = _find(canonical);
        final seeds = f == null ? const <_EpreuveSeed>[] : _epreuvesOf(f);
        result = result
            .where((r) => !seeds.any((e) => _same(r.subject, e.name)));
      }
    }
    final epreuve = query.epreuve?.trim() ?? '';
    if (epreuve.isNotEmpty) {
      result = result.where((r) => _same(r.subject, epreuve));
    }
    final subject = query.subject?.trim() ?? '';
    if (subject.isNotEmpty) {
      result = result.where((r) => _same(r.subject, subject));
    }
    if (query.kind != null) {
      result = result.where((r) => r.kind == query.kind);
    }
    if (query.year != null) {
      result = result.where((r) => r.sessionYear == query.year);
    }
    final q = query.search?.trim().toLowerCase() ?? '';
    if (q.isNotEmpty) {
      result = result.where(
        (r) => [r.title, r.subject, r.chapter, r.source, r.originalAuthor]
            .any((field) => (field ?? '').toLowerCase().contains(q)),
      );
    }

    final sorted = result.toList();
    int byRecent(Resource a, Resource b) {
      final year = (b.sessionYear ?? 0).compareTo(a.sessionYear ?? 0);
      if (year != 0) return year;
      return (b.createdTime ?? DateTime(2000))
          .compareTo(a.createdTime ?? DateTime(2000));
    }

    switch (query.sort) {
      case ResourceSort.recent:
        sorted.sort(byRecent);
      case ResourceSort.popular:
        sorted.sort((a, b) {
          final opens = b.openCount.compareTo(a.openCount);
          return opens != 0 ? opens : byRecent(a, b);
        });
      case ResourceSort.subject:
        sorted.sort((a, b) {
          final s = (a.subject ?? '').compareTo(b.subject ?? '');
          return s != 0 ? s : byRecent(a, b);
        });
    }

    final safeSize = size.clamp(1, 50).toInt();
    final safePage = page < 1 ? 1 : page;
    final start = (safePage - 1) * safeSize;
    return ResourcePage(
      items: sorted.skip(start).take(safeSize).toList(),
      total: sorted.length,
      page: safePage,
      size: safeSize,
      totalPages: sorted.isEmpty ? 0 : (sorted.length / safeSize).ceil(),
    );
  }

  /// `POST /community/resources/{x_id}/open` : compte une ouverture.
  OpenedResource? open(String xId) {
    final index = resources.indexWhere((r) => r.xId == xId);
    if (index < 0) return null;
    final updated =
        resources[index].copyWith(openCount: resources[index].openCount + 1);
    resources[index] = updated;
    return OpenedResource(url: updated.url, openCount: updated.openCount);
  }

  /// `POST /community/resources` : la fiche attend la validation d'un admin.
  void propose(ResourceDraft draft) => pending.add(draft);

  /// `POST /community/reports` : `false` si la fiche est déjà signalée.
  bool report(String xId, ReportReason reason, String? details) {
    if (reports.containsKey(xId)) return false;
    reports[xId] = reason;
    return true;
  }

  // --- Jeu de données -----------------------------------------------------

  void _add(
    String filiere,
    String subject,
    ResourceKind kind,
    String title,
    String slug, {
    int? year,
    int opens = 0,
    String? chapter,
    String? author,
    String? description,
    String by = 'Awa',
  }) {
    final n = _sequence++;
    resources.add(
      Resource(
        xId: 'rsc${n.toString().padLeft(6, '0')}',
        title: title,
        url: 'https://www.fomesoutra.com/bts/$slug',
        domain: 'fomesoutra.com',
        filiere: filiere,
        subject: subject,
        source: 'Fomesoutra',
        description: description,
        kind: kind,
        chapter: chapter,
        sessionYear: year,
        originalAuthor: author,
        openCount: opens,
        createdTime: DateTime(2026, 9, 1).add(Duration(days: n)),
        authorPseudo: by,
      ),
    );
  }

  void _seed() {
    const sujet = ResourceKind.sujet;
    const corrige = ResourceKind.corrige;
    const cours = ResourceKind.cours;
    const td = ResourceKind.td;
    const autre = ResourceKind.autre;

    // --- RIT : 14 fiches, une épreuve encore vide (la soutenance) ---
    _add('RIT', 'Réseaux informatiques', sujet,
        'Sujet de réseaux informatiques, session 2025', 'rit/reseaux-sujet-2025',
        year: 2025, opens: 214);
    _add('RIT', 'Réseaux informatiques', corrige,
        'Corrigé de réseaux informatiques, session 2025',
        'rit/reseaux-corrige-2025',
        year: 2025, opens: 187, author: 'M. Kouassi', by: 'Prof. Koné');
    _add('RIT', 'Réseaux informatiques', sujet,
        'Sujet de réseaux informatiques, session 2024', 'rit/reseaux-sujet-2024',
        year: 2024, opens: 156);
    _add('RIT', 'Réseaux informatiques', cours,
        'Cours : adressage IPv4 et découpage en sous-réseaux',
        'rit/cours-adressage-ipv4',
        opens: 342,
        chapter: 'Adressage IP',
        author: 'Prof. Koné',
        description: 'Masques, VLSM et exercices corrigés pas à pas.',
        by: 'Prof. Koné');
    _add('RIT', 'Réseaux informatiques', td,
        'TD : routage statique et tables de routage', 'rit/td-routage-statique',
        opens: 98, chapter: 'Routage', by: 'Yao');
    _add('RIT', 'Télécommunications', sujet,
        'Sujet de télécommunications, session 2025', 'rit/telecoms-sujet-2025',
        year: 2025, opens: 131);
    _add('RIT', 'Télécommunications', corrige,
        'Corrigé de télécommunications, session 2024',
        'rit/telecoms-corrige-2024',
        year: 2024, opens: 77, by: 'Prof. Koné');
    _add('RIT', 'Télécommunications', cours,
        'Cours : modulations numériques (ASK, FSK, PSK)',
        'rit/cours-modulations-numeriques',
        opens: 120, chapter: 'Transmission du signal', by: 'Fatou');
    _add('RIT', 'Mathématiques générales', sujet,
        'Sujet de mathématiques générales, session 2025',
        'rit/maths-sujet-2025',
        year: 2025, opens: 203);
    _add('RIT', 'Mathématiques générales', corrige,
        'Corrigé de mathématiques générales, session 2025',
        'rit/maths-corrige-2025',
        year: 2025, opens: 190, by: 'Prof. Koné');
    _add('RIT', 'Mathématiques générales', td,
        'TD : séries de Fourier, 12 exercices', 'rit/td-series-de-fourier',
        opens: 64, chapter: 'Séries de Fourier', by: 'Yao');
    _add('RIT', 'Travaux pratiques réseaux', td,
        'TP : configurer des VLAN sur un commutateur', 'rit/tp-vlan-commutateur',
        opens: 88, chapter: 'Commutation', by: 'Fatou');
    _add('RIT', 'Économie générale', cours,
        'Cours d’économie générale, tronc commun des filières industrielles',
        'rit/cours-economie-generale',
        opens: 45, by: 'Mariam');
    _add('RIT', 'Français', autre,
        'Méthode du résumé de texte et de la discussion',
        'rit/methode-resume-de-texte',
        opens: 52, by: 'Mariam');

    // --- IDA : 13 fiches ---
    _add('IDA', 'Algorithmique et programmation', sujet,
        'Sujet d’algorithmique, session 2025', 'ida/algo-sujet-2025',
        year: 2025, opens: 260);
    _add('IDA', 'Algorithmique et programmation', corrige,
        'Corrigé d’algorithmique, session 2025', 'ida/algo-corrige-2025',
        year: 2025, opens: 231, by: 'Prof. Koné');
    _add('IDA', 'Algorithmique et programmation', sujet,
        'Sujet d’algorithmique, session 2024', 'ida/algo-sujet-2024',
        year: 2024, opens: 144);
    _add('IDA', 'Algorithmique et programmation', cours,
        'Cours : les tris (bulles, insertion, rapide)', 'ida/cours-les-tris',
        opens: 175, chapter: 'Algorithmes de tri', by: 'Ibrahim');
    _add('IDA', 'Algorithmique et programmation', td,
        'TD : récursivité, 15 exercices corrigés', 'ida/td-recursivite',
        opens: 109, chapter: 'Récursivité', by: 'Ibrahim');
    _add('IDA', 'Bases de données', sujet,
        'Sujet de bases de données, session 2025', 'ida/bdd-sujet-2025',
        year: 2025, opens: 166);
    _add('IDA', 'Bases de données', corrige,
        'Corrigé de bases de données, session 2025', 'ida/bdd-corrige-2025',
        year: 2025, opens: 140, by: 'Prof. Koné');
    _add('IDA', 'Bases de données', cours,
        'Cours : du MCD au modèle relationnel (Merise)', 'ida/cours-merise-mcd',
        opens: 205, chapter: 'Merise', author: 'Mme Bamba', by: 'Awa');
    _add('IDA', 'Bases de données', td,
        'TD : requêtes SQL avec jointures', 'ida/td-sql-jointures',
        opens: 92, chapter: 'SQL', by: 'Ibrahim');
    _add('IDA', 'Mathématiques générales', sujet,
        'Sujet de mathématiques générales, session 2024',
        'ida/maths-sujet-2024',
        year: 2024, opens: 118);
    _add('IDA', 'Développement d’applications', td,
        'TP : une API REST pas à pas', 'ida/tp-api-rest',
        opens: 73, chapter: 'Services web', by: 'Ibrahim');
    _add('IDA', 'Développement d’applications', autre,
        'Grille de notation de l’épreuve pratique', 'ida/grille-epreuve-pratique',
        opens: 38, by: 'Prof. Koné');
    _add('IDA', 'Anglais', cours, 'Vocabulaire d’anglais technique en informatique',
        'ida/anglais-technique-vocabulaire',
        opens: 41, by: 'Mariam');

    // --- FCGE : 13 fiches ---
    _add('FCGE', 'Comptabilité générale', sujet,
        'Sujet de comptabilité générale, session 2025', 'fcge/compta-sujet-2025',
        year: 2025, opens: 310);
    _add('FCGE', 'Comptabilité générale', corrige,
        'Corrigé de comptabilité générale, session 2025',
        'fcge/compta-corrige-2025',
        year: 2025, opens: 288, by: 'Prof. Koné');
    _add('FCGE', 'Comptabilité générale', sujet,
        'Sujet de comptabilité générale, session 2023', 'fcge/compta-sujet-2023',
        year: 2023, opens: 97);
    _add('FCGE', 'Comptabilité générale', cours,
        'Cours : les amortissements selon le SYSCOHADA',
        'fcge/cours-amortissements-syscohada',
        opens: 221, chapter: 'Amortissements', author: 'M. Traoré', by: 'Koffi');
    _add('FCGE', 'Comptabilité générale', td,
        'TD : écritures d’inventaire', 'fcge/td-ecritures-inventaire',
        opens: 86, chapter: 'Travaux d’inventaire', by: 'Koffi');
    _add('FCGE', 'Fiscalité', sujet, 'Sujet de fiscalité, session 2025',
        'fcge/fiscalite-sujet-2025',
        year: 2025, opens: 154);
    _add('FCGE', 'Fiscalité', corrige, 'Corrigé de fiscalité, session 2024',
        'fcge/fiscalite-corrige-2024',
        year: 2024, opens: 102, by: 'Prof. Koné');
    _add('FCGE', 'Fiscalité', cours, 'Cours : la TVA, champ d’application et calcul',
        'fcge/cours-tva',
        opens: 133, chapter: 'TVA', by: 'Koffi');
    _add('FCGE', 'Mathématiques financières', sujet,
        'Sujet de mathématiques financières, session 2024',
        'fcge/maths-fi-sujet-2024',
        year: 2024, opens: 111);
    _add('FCGE', 'Mathématiques financières', td,
        'TD : intérêts composés et annuités', 'fcge/td-interets-composes',
        opens: 69, chapter: 'Intérêts composés', by: 'Mariam');
    _add('FCGE', 'Étude de cas de gestion', sujet,
        'Étude de cas de gestion, session 2025', 'fcge/etude-de-cas-2025',
        year: 2025, opens: 126);
    _add('FCGE', 'Droit', cours, 'Cours de droit commercial OHADA',
        'fcge/cours-droit-ohada',
        opens: 58, by: 'Mariam');
    _add('FCGE', 'Économie générale', autre,
        'Fiches de révision d’économie générale', 'fcge/fiches-economie',
        opens: 47, by: 'Koffi');

    // --- Les 30 autres filières : couverture inégale (0 à 4 épreuves) ---
    var rank = 0;
    for (final f in AppConstants.btsFilieres) {
      if (const {'RIT', 'IDA', 'FCGE'}.contains(f.code)) continue;
      final seeds = _epreuvesOf(f);
      final covered = switch (f.code) {
        'GEC' || 'ELT' => 4,
        _ => rank % 4,
      };
      rank++;
      for (var i = 0; i < covered; i++) {
        final e = seeds[i];
        final slug = '${f.code.toLowerCase()}/sujet-${i + 1}-2024';
        _add(f.code, e.name, sujet, 'Sujet : ${e.name}, session 2024', slug,
            year: 2024, opens: 12 + 7 * i, by: 'Mariam');
        if (i == 0) {
          _add(f.code, e.name, corrige, 'Corrigé : ${e.name}, session 2024',
              '${f.code.toLowerCase()}/corrige-1-2024',
              year: 2024, opens: 9, by: 'Prof. Koné');
        }
      }
    }
  }
}

class _EpreuveSeed {
  const _EpreuveSeed(this.name, this.nature, this.coefficient);

  final String name;
  final EpreuveNature nature;
  final int coefficient;
}
