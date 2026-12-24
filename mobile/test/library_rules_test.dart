import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/features/library/data/models/library_models.dart';
import 'package:stoudent/features/library/domain/entities/library.dart';
import 'package:stoudent/shared/mock/mock_library.dart';

FiliereCoverage _f(
  String code,
  ProgrammeFamily family, {
  int documents = 0,
  int epreuves = 10,
  int covered = 0,
}) {
  return FiliereCoverage(
    code: code,
    name: 'Filière $code',
    family: family,
    documents: documents,
    epreuves: epreuves,
    epreuvesCovered: covered,
  );
}

void main() {
  group('Couverture d’une filière', () {
    test('« 8/10 épreuves avec des documents »', () {
      final f = _f('RIT', ProgrammeFamily.industrielle, covered: 8);
      expect(f.coverageLabel, '8/10 épreuves avec des documents');
      expect(f.coverageRatio, closeTo(0.8, 1e-9));
    });

    test('sans épreuve connue, la barre reste vide (pas de division par 0)', () {
      final f = _f('X', ProgrammeFamily.tertiaire, epreuves: 0);
      expect(f.coverageRatio, 0);
    });

    test('nombre de documents : pluriel, singulier, « à compléter »', () {
      expect(_f('A', ProgrammeFamily.tertiaire, documents: 12).documentsLabel,
          '12 documents');
      expect(_f('A', ProgrammeFamily.tertiaire, documents: 1).documentsLabel,
          '1 document');
      expect(_f('A', ProgrammeFamily.tertiaire).documentsLabel, 'à compléter');
    });
  });

  group('Filière du membre en premier', () {
    final overview = ProgrammeOverview(
      source: 'test',
      filieres: [
        _f('ELT', ProgrammeFamily.industrielle),
        _f('IDA', ProgrammeFamily.industrielle),
        _f('RIT', ProgrammeFamily.industrielle),
        _f('FCGE', ProgrammeFamily.tertiaire),
        _f('GEC', ProgrammeFamily.tertiaire),
      ],
    );

    test('elle passe en tête de sa famille, le reste garde son ordre', () {
      final codes = overview
          .ofFamily(ProgrammeFamily.industrielle, memberFiliere: 'RIT')
          .map((f) => f.code);
      expect(codes, ['RIT', 'ELT', 'IDA']);
    });

    test('l’autre famille n’est pas touchée', () {
      final codes = overview
          .ofFamily(ProgrammeFamily.tertiaire, memberFiliere: 'RIT')
          .map((f) => f.code);
      expect(codes, ['FCGE', 'GEC']);
    });

    test('un ancien code est converti (FC → FCGE), la casse est ignorée', () {
      expect(overview.ownFiliere('FC')?.code, 'FCGE');
      expect(overview.ownFiliere(' rit ')?.code, 'RIT');
    });

    test('une filière hors BTS, ou absente, ne change rien', () {
      expect(overview.ownFiliere('Droit privé'), isNull);
      expect(overview.ownFiliere(null), isNull);
      final codes = overview
          .ofFamily(ProgrammeFamily.industrielle, memberFiliere: 'Droit privé')
          .map((f) => f.code);
      expect(codes, ['ELT', 'IDA', 'RIT']);
    });
  });

  test('poids d’une épreuve dans la note, en pourcentage arrondi', () {
    const e = Epreuve(
      name: 'Réseaux',
      nature: EpreuveNature.ecrite,
      coefficient: 4,
      total: 0,
      kinds: {},
    );
    expect(e.weightPercent(16), 25);
    expect(e.weightPercent(0), 0);
    expect(e.isEmpty, isTrue);
  });

  group('Proposer un document : bornes du serveur', () {
    ResourceDraft draft({
      String title = 'Sujet de maths générales',
      String url = 'https://www.fomesoutra.com/bts/maths',
      String filiere = 'RIT',
      int? year,
    }) {
      return ResourceDraft(
        title: title,
        url: url,
        filiere: filiere,
        kind: ResourceKind.sujet,
        sessionYear: year,
      );
    }

    test('une proposition complète est recevable', () {
      expect(draft(year: 2025).validate(), isNull);
    });

    test('titre de 5 caractères au moins', () {
      expect(draft(title: 'Abc').validate(), isNotNull);
      expect(draft(title: 'Abcde').validate(), isNull);
    });

    test('le lien doit être en http ou https', () {
      expect(draft(url: 'ftp://exemple.com/doc').validate(), isNotNull);
      expect(draft(url: 'fomesoutra.com/doc').validate(), isNotNull);
      expect(draft(url: 'http://exemple.com/doc').validate(), isNull);
    });

    test('année de session entre 1990 et 2100', () {
      expect(draft(year: 1989).validate(), isNotNull);
      expect(draft(year: 2101).validate(), isNotNull);
      expect(draft(year: 1990).validate(), isNull);
    });

    test('les champs vides ne sont pas envoyés', () {
      final json = ResourceModel.draftToJson(
        const ResourceDraft(
          title: '  Sujet de maths  ',
          url: 'https://exemple.com/a',
          filiere: 'RIT',
          kind: ResourceKind.td,
          subject: '   ',
        ),
      );
      expect(json, {
        'title': 'Sujet de maths',
        'url': 'https://exemple.com/a',
        'filiere': 'RIT',
        'kind': 'td',
      });
    });
  });

  test('filtres envoyés à /community/resources', () {
    final json = ResourceModel.queryToJson(
      const ResourceQuery(filiere: 'RIT', other: true, year: 2024)
          .copyWith(kind: ResourceKind.corrige, search: ' vlan '),
      page: 2,
      size: 20,
    );
    expect(json, {
      'filiere': 'RIT',
      'other': true,
      'kind': 'corrige',
      'year': 2024,
      'q': 'vlan',
      'sort': 'recent',
      'page': 2,
      'size': 20,
    });
  });

  test('lecture d’une fiche et d’une répartition par type', () {
    final resource = ResourceModel.fromJson({
      'x_id': 'abc12345',
      'title': 'Sujet 2025',
      'url': 'https://www.fomesoutra.com/x',
      'domain': 'fomesoutra.com',
      'filiere': 'RIT',
      'kind': 'sujet',
      'session_year': 2025,
      'source': null,
      'open_count': 7,
      'created_time': '2026-01-15T14:30:00Z',
      'author': {'pseudo': 'Awa'},
    });
    expect(resource.kind, ResourceKind.sujet);
    expect(resource.sessionYear, 2025);
    expect(resource.sourceLabel, 'fomesoutra.com');
    expect(resource.authorPseudo, 'Awa');
    expect(kindCountsFromJson({'sujet': 3, 'cours': 0, 'td': 1}),
        {ResourceKind.sujet: 3, ResourceKind.td: 1});
  });

  group('Jeu de démonstration de la bibliothèque', () {
    final library = MockLibrary();

    test('33 filières, couverture calculée à partir des fiches', () {
      final overview = library.overview();
      expect(overview.filieres, hasLength(33));
      for (final f in overview.filieres) {
        expect(f.epreuvesCovered, lessThanOrEqualTo(f.epreuves));
        final detail = library.filiere(f.code)!;
        expect(detail.epreuves.where((e) => !e.isEmpty).length,
            f.epreuvesCovered);
        expect(
          detail.epreuves.fold<int>(0, (s, e) => s + e.total) +
              detail.otherTotal,
          f.documents,
        );
      }
    });

    test('RIT, IDA et FCGE : 5 épreuves, 12 documents au moins, tous types', () {
      for (final code in ['RIT', 'IDA', 'FCGE']) {
        final detail = library.filiere(code)!;
        expect(detail.epreuves, hasLength(5));
        final page = library.search(
          ResourceQuery(filiere: code),
          page: 1,
          size: 50,
        );
        expect(page.total, greaterThanOrEqualTo(12));
        expect(page.items.map((r) => r.kind).toSet(),
            containsAll(ResourceKind.values));
        expect(
          page.items.every(
            (r) => r.url.startsWith('https://www.fomesoutra.com/'),
          ),
          isTrue,
        );
      }
    });

    test('« autres documents » : ceux rattachés à aucune épreuve', () {
      final detail = library.filiere('RIT')!;
      final names = detail.epreuves.map((e) => e.name.toLowerCase()).toSet();
      final others = library.search(
        const ResourceQuery(filiere: 'RIT', other: true),
        page: 1,
        size: 50,
      );
      expect(others.total, detail.otherTotal);
      expect(others.total, greaterThan(0));
      expect(
        others.items.every((r) => !names.contains(r.subject?.toLowerCase())),
        isTrue,
      );
    });

    test('pagination et ouverture comptée', () {
      final first = library.search(
        const ResourceQuery(filiere: 'RIT'),
        page: 1,
        size: 5,
      );
      expect(first.items, hasLength(5));
      expect(first.totalPages, (first.total / 5).ceil());
      expect(first.hasMore, isTrue);

      final doc = first.items.first;
      final opened = library.open(doc.xId)!;
      expect(opened.openCount, doc.openCount + 1);
      expect(opened.url, doc.url);
    });
  });
}
