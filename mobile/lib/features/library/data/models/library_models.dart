import '../../../../core/utils/api_date.dart';
import '../../domain/entities/library.dart';

/// Lecture et écriture JSON de la bibliothèque.
///
/// Chaque classe ne fait que traduire le JSON de l'API en entité du domaine
/// (et l'inverse pour une proposition).

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? 0;
}

String? _text(dynamic value) {
  if (value == null) return null;
  final text = '$value'.trim();
  return text.isEmpty ? null : text;
}

/// `{"sujet": 3, "cours": 1}` → répartition par type, sans les zéros.
KindCounts kindCountsFromJson(dynamic json) {
  final source = _map(json);
  return {
    for (final kind in ResourceKind.values)
      if (_int(source[kind.apiValue]) > 0)
        kind: _int(source[kind.apiValue]),
  };
}

class ProgrammeOverviewModel {
  const ProgrammeOverviewModel._();

  static ProgrammeOverview fromJson(dynamic json) {
    final data = _map(json);
    final filieres = data['filieres'] is List ? data['filieres'] as List : [];
    return ProgrammeOverview(
      source: _text(data['source']) ?? '',
      filieres: [
        for (final raw in filieres)
          FiliereCoverage(
            code: '${_map(raw)['code'] ?? ''}',
            name: '${_map(raw)['name'] ?? ''}',
            family: ProgrammeFamily.fromApi(_text(_map(raw)['family'])),
            documents: _int(_map(raw)['documents']),
            epreuves: _int(_map(raw)['epreuves']),
            epreuvesCovered: _int(_map(raw)['epreuves_covered']),
          ),
      ],
    );
  }
}

class ProgrammeFiliereModel {
  const ProgrammeFiliereModel._();

  static ProgrammeFiliere fromJson(dynamic json) {
    final data = _map(json);
    final epreuves = data['epreuves'] is List ? data['epreuves'] as List : [];
    final other = _map(data['other']);
    return ProgrammeFiliere(
      source: _text(data['source']) ?? '',
      code: '${data['code'] ?? ''}',
      name: '${data['name'] ?? ''}',
      family: ProgrammeFamily.fromApi(_text(data['family'])),
      coefficients: _int(data['coefficients']),
      epreuves: [
        for (final raw in epreuves)
          Epreuve(
            name: '${_map(raw)['name'] ?? ''}',
            nature: EpreuveNature.fromApi(_text(_map(raw)['nature'])),
            coefficient: _int(_map(raw)['coefficient']),
            total: _int(_map(raw)['total']),
            kinds: kindCountsFromJson(_map(raw)['kinds']),
          ),
      ],
      otherTotal: _int(other['total']),
      otherKinds: kindCountsFromJson(other['kinds']),
    );
  }
}

class ResourceModel {
  const ResourceModel._();

  static Resource fromJson(dynamic json) {
    final data = _map(json);
    final year = data['session_year'];
    return Resource(
      xId: '${data['x_id'] ?? ''}',
      title: '${data['title'] ?? ''}',
      url: '${data['url'] ?? ''}',
      domain: '${data['domain'] ?? ''}',
      filiere: '${data['filiere'] ?? ''}',
      subject: _text(data['subject']),
      source: _text(data['source']),
      description: _text(data['description']),
      kind: ResourceKind.fromApi(_text(data['kind'])),
      chapter: _text(data['chapter']),
      sessionYear: year == null ? null : _int(year),
      originalAuthor: _text(data['original_author']),
      openCount: _int(data['open_count']),
      createdTime: parseApiDate(data['created_time']),
      authorPseudo: _text(_map(data['author'])['pseudo']) ?? 'Membre',
    );
  }

  static ResourcePage pageFromJson(dynamic json) {
    final data = _map(json);
    final items = data['items'] is List ? data['items'] as List : [];
    return ResourcePage(
      items: [for (final raw in items) fromJson(raw)],
      total: _int(data['total']),
      page: _int(data['page']),
      size: _int(data['size']),
      totalPages: _int(data['total_pages']),
    );
  }

  /// Corps de `POST /community/resources` : les champs vides sont omis.
  static Map<String, dynamic> draftToJson(ResourceDraft draft) {
    String? clean(String? value) => _text(value);
    return {
      'title': draft.title.trim(),
      'url': draft.url.trim(),
      'filiere': draft.filiere.trim(),
      'kind': draft.kind.apiValue,
      if (clean(draft.subject) != null) 'subject': clean(draft.subject),
      if (clean(draft.source) != null) 'source': clean(draft.source),
      if (clean(draft.description) != null)
        'description': clean(draft.description),
      if (clean(draft.chapter) != null) 'chapter': clean(draft.chapter),
      if (draft.sessionYear != null) 'session_year': draft.sessionYear,
      if (clean(draft.originalAuthor) != null)
        'original_author': clean(draft.originalAuthor),
    };
  }

  /// Paramètres de `GET /community/resources`.
  static Map<String, dynamic> queryToJson(
    ResourceQuery query, {
    required int page,
    required int size,
  }) {
    return {
      if (_text(query.filiere) != null) 'filiere': query.filiere!.trim(),
      if (_text(query.epreuve) != null) 'epreuve': query.epreuve!.trim(),
      if (query.other) 'other': true,
      if (_text(query.subject) != null) 'subject': query.subject!.trim(),
      if (query.kind != null) 'kind': query.kind!.apiValue,
      if (query.year != null) 'year': query.year,
      if (_text(query.search) != null) 'q': query.search!.trim(),
      'sort': query.sort.apiValue,
      'page': page,
      'size': size,
    };
  }

  static OpenedResource openedFromJson(dynamic json, {required String fallbackUrl}) {
    final data = _map(json);
    return OpenedResource(
      url: _text(data['url']) ?? fallbackUrl,
      openCount: _int(data['open_count']),
    );
  }
}
