import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';

/// Famille d'une filière du BTS (`family` de l'API).
enum ProgrammeFamily {
  industrielle('industrielle', 'Filières industrielles'),
  tertiaire('tertiaire', 'Filières tertiaires');

  const ProgrammeFamily(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ProgrammeFamily fromApi(String? value) => values.firstWhere(
        (f) => f.apiValue == value,
        orElse: () => ProgrammeFamily.industrielle,
      );
}

/// Nature d'une épreuve officielle.
enum EpreuveNature {
  ecrite('écrite', 'Écrite'),
  pratique('pratique', 'Pratique'),
  orale('orale', 'Orale');

  const EpreuveNature(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EpreuveNature fromApi(String? value) => values.firstWhere(
        (n) => n.apiValue == value,
        orElse: () => EpreuveNature.ecrite,
      );
}

/// Type d'un document de la bibliothèque.
enum ResourceKind {
  sujet('sujet', 'Sujet', 'Sujets d’examen'),
  corrige('corrige', 'Corrigé', 'Corrigés'),
  cours('cours', 'Cours', 'Cours'),
  td('td', 'TD', 'TD et exercices'),
  autre('autre', 'Document', 'Autres');

  const ResourceKind(this.apiValue, this.label, this.plural);

  final String apiValue;
  final String label;
  final String plural;

  static ResourceKind fromApi(String? value) => values.firstWhere(
        (k) => k.apiValue == value,
        orElse: () => ResourceKind.autre,
      );
}

/// Tri de la liste des documents.
enum ResourceSort {
  recent('recent', 'Récents'),
  popular('popular', 'Populaires'),
  subject('subject', 'Par matière');

  const ResourceSort(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ResourceSort fromApi(String? value) => values.firstWhere(
        (s) => s.apiValue == value,
        orElse: () => ResourceSort.recent,
      );
}

/// Motif de signalement. Pour un document, tous les motifs sont proposés
/// (`broken_link` et `copyright` n'existent que pour une ressource).
enum ReportReason {
  spam('spam', 'Spam ou publicité'),
  offensive('offensive', 'Propos offensants'),
  offTopic('off_topic', 'Hors sujet'),
  plagiarism('plagiarism', 'Copie sans attribution'),
  copyright('copyright', 'Je suis l’auteur, retirez-le'),
  brokenLink('broken_link', 'Lien cassé'),
  other('other', 'Autre');

  const ReportReason(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportReason fromApi(String? value) => values.firstWhere(
        (r) => r.apiValue == value,
        orElse: () => ReportReason.other,
      );
}

/// Nombre de documents par type (`kinds` de l'API).
typedef KindCounts = Map<ResourceKind, int>;

/// Une filière dans la vue d'ensemble du programme, avec sa couverture.
class FiliereCoverage extends Equatable {
  const FiliereCoverage({
    required this.code,
    required this.name,
    required this.family,
    required this.documents,
    required this.epreuves,
    required this.epreuvesCovered,
  });

  final String code;
  final String name;
  final ProgrammeFamily family;

  /// Nombre de documents de la filière.
  final int documents;

  /// Nombre d'épreuves officielles, et de celles qui ont au moins un document.
  final int epreuves;
  final int epreuvesCovered;

  String get label => '$code · $name';

  /// Part des épreuves couvertes, entre 0 et 1 (0 sans épreuve connue).
  double get coverageRatio {
    if (epreuves <= 0) return 0;
    return (epreuvesCovered / epreuves).clamp(0, 1).toDouble();
  }

  /// « 8/10 épreuves avec des documents ».
  String get coverageLabel =>
      '$epreuvesCovered/$epreuves épreuves avec des documents';

  /// « 12 documents », « 1 document », ou « à compléter » s'il n'y en a pas.
  String get documentsLabel {
    if (documents <= 0) return 'à compléter';
    return documents == 1 ? '1 document' : '$documents documents';
  }

  @override
  List<Object?> get props =>
      [code, name, family, documents, epreuves, epreuvesCovered];
}

/// Vue d'ensemble : les 33 filières et leur couverture.
class ProgrammeOverview extends Equatable {
  const ProgrammeOverview({required this.source, required this.filieres});

  /// Origine des épreuves et coefficients (citée à l'écran).
  final String source;
  final List<FiliereCoverage> filieres;

  /// La filière du membre, si elle fait partie du programme du BTS (un
  /// ancien code est converti, la casse est ignorée).
  FiliereCoverage? ownFiliere(String? memberFiliere) {
    if (memberFiliere == null || memberFiliere.trim().isEmpty) return null;
    final code = AppConstants.canonicalFiliere(memberFiliere).toLowerCase();
    for (final f in filieres) {
      if (f.code.toLowerCase() == code) return f;
    }
    return null;
  }

  /// Les filières d'une famille, dans l'ordre du programme ; celle du
  /// membre passe en premier.
  List<FiliereCoverage> ofFamily(
    ProgrammeFamily family, {
    String? memberFiliere,
  }) {
    final own = ownFiliere(memberFiliere);
    final list = filieres.where((f) => f.family == family).toList();
    if (own != null && list.remove(own)) list.insert(0, own);
    return list;
  }

  /// Nombre total de documents.
  int get totalDocuments => filieres.fold(0, (sum, f) => sum + f.documents);

  @override
  List<Object?> get props => [source, filieres];
}

/// Une épreuve officielle et les documents qui la préparent.
class Epreuve extends Equatable {
  const Epreuve({
    required this.name,
    required this.nature,
    required this.coefficient,
    required this.total,
    required this.kinds,
  });

  final String name;
  final EpreuveNature nature;
  final int coefficient;

  /// Nombre de documents, et leur répartition par type.
  final int total;
  final KindCounts kinds;

  bool get isEmpty => total <= 0;

  /// Poids de l'épreuve dans la note, en pourcentage arrondi (0 si le total
  /// des coefficients est inconnu).
  int weightPercent(int totalCoefficients) {
    if (totalCoefficients <= 0) return 0;
    return (coefficient / totalCoefficients * 100).round();
  }

  @override
  List<Object?> get props => [name, nature, coefficient, total, kinds];
}

/// Le programme d'une filière : ses épreuves, plus les « autres documents ».
class ProgrammeFiliere extends Equatable {
  const ProgrammeFiliere({
    required this.source,
    required this.code,
    required this.name,
    required this.family,
    required this.coefficients,
    required this.epreuves,
    required this.otherTotal,
    required this.otherKinds,
  });

  final String source;
  final String code;
  final String name;
  final ProgrammeFamily family;

  /// Total des coefficients.
  final int coefficients;
  final List<Epreuve> epreuves;

  /// Documents rattachés à aucune épreuve.
  final int otherTotal;
  final KindCounts otherKinds;

  String get label => '$code · $name';

  Epreuve? epreuveNamed(String? name) {
    if (name == null) return null;
    for (final e in epreuves) {
      if (e.name.toLowerCase() == name.toLowerCase()) return e;
    }
    return null;
  }

  @override
  List<Object?> get props => [
        source,
        code,
        name,
        family,
        coefficients,
        epreuves,
        otherTotal,
        otherKinds,
      ];
}

/// Une fiche de la bibliothèque : un LIEN vers un document hébergé ailleurs.
class Resource extends Equatable {
  const Resource({
    required this.xId,
    required this.title,
    required this.url,
    required this.domain,
    required this.filiere,
    required this.kind,
    required this.openCount,
    required this.authorPseudo,
    this.subject,
    this.source,
    this.description,
    this.chapter,
    this.sessionYear,
    this.originalAuthor,
    this.createdTime,
  });

  final String xId;
  final String title;
  final String url;

  /// Hébergeur du document (`fomesoutra.com`).
  final String domain;
  final String filiere;
  final String? subject;
  final String? source;
  final String? description;
  final ResourceKind kind;
  final String? chapter;
  final int? sessionYear;
  final String? originalAuthor;
  final int openCount;
  final DateTime? createdTime;

  /// Pseudo du membre qui a proposé la fiche.
  final String authorPseudo;

  /// Source citée : celle saisie, sinon l'hébergeur.
  String get sourceLabel {
    final s = source?.trim() ?? '';
    return s.isNotEmpty ? s : domain;
  }

  /// Vrai si la fiche est rangée dans une étagère commune à plusieurs
  /// filières (« Tronc commun », FI, FT) : ce n'est pas une filière à
  /// reporter dans une question.
  bool get isSharedShelf => sharedShelves.contains(filiere);

  static const sharedShelves = {'Tronc commun', 'FI', 'FT'};

  Resource copyWith({int? openCount}) {
    return Resource(
      xId: xId,
      title: title,
      url: url,
      domain: domain,
      filiere: filiere,
      kind: kind,
      openCount: openCount ?? this.openCount,
      authorPseudo: authorPseudo,
      subject: subject,
      source: source,
      description: description,
      chapter: chapter,
      sessionYear: sessionYear,
      originalAuthor: originalAuthor,
      createdTime: createdTime,
    );
  }

  @override
  List<Object?> get props => [
        xId,
        title,
        url,
        domain,
        filiere,
        subject,
        source,
        description,
        kind,
        chapter,
        sessionYear,
        originalAuthor,
        openCount,
        createdTime,
        authorPseudo,
      ];
}

/// Une page de documents (`Paged<Resource>`).
class ResourcePage extends Equatable {
  const ResourcePage({
    required this.items,
    required this.total,
    required this.page,
    required this.size,
    required this.totalPages,
  });

  final List<Resource> items;
  final int total;
  final int page;
  final int size;
  final int totalPages;

  bool get hasMore => page < totalPages;

  @override
  List<Object?> get props => [items, total, page, size, totalPages];
}

/// Filtres de la liste des documents (hors numéro de page).
class ResourceQuery extends Equatable {
  const ResourceQuery({
    this.filiere,
    this.epreuve,
    this.other = false,
    this.subject,
    this.kind,
    this.year,
    this.search,
    this.sort = ResourceSort.recent,
  });

  final String? filiere;

  /// Nom de l'épreuve officielle.
  final String? epreuve;

  /// `true` : les documents rattachés à aucune épreuve.
  final bool other;
  final String? subject;
  final ResourceKind? kind;
  final int? year;
  final String? search;
  final ResourceSort sort;

  /// Copie avec d'autres filtres. Les paramètres `clear…` remettent un
  /// filtre à « tous ».
  ResourceQuery copyWith({
    ResourceKind? kind,
    bool clearKind = false,
    int? year,
    bool clearYear = false,
    String? search,
    ResourceSort? sort,
  }) {
    final text = search?.trim();
    return ResourceQuery(
      filiere: filiere,
      epreuve: epreuve,
      other: other,
      subject: subject,
      kind: clearKind ? null : (kind ?? this.kind),
      year: clearYear ? null : (year ?? this.year),
      search: search == null ? this.search : (text!.isEmpty ? null : text),
      sort: sort ?? this.sort,
    );
  }

  @override
  List<Object?> get props =>
      [filiere, epreuve, other, subject, kind, year, search, sort];
}

/// Résultat de « Ouvrir » : l'adresse à ouvrir et le compteur à jour.
class OpenedResource extends Equatable {
  const OpenedResource({required this.url, required this.openCount});

  final String url;
  final int openCount;

  @override
  List<Object?> get props => [url, openCount];
}

/// Un document proposé par un membre (publié après validation d'un admin).
class ResourceDraft extends Equatable {
  const ResourceDraft({
    required this.title,
    required this.url,
    required this.filiere,
    required this.kind,
    this.subject,
    this.source,
    this.description,
    this.chapter,
    this.sessionYear,
    this.originalAuthor,
  });

  final String title;
  final String url;
  final String filiere;
  final ResourceKind kind;
  final String? subject;
  final String? source;
  final String? description;
  final String? chapter;
  final int? sessionYear;
  final String? originalAuthor;

  // --- Bornes du serveur ---
  static const int titleMin = 5;
  static const int titleMax = 200;
  static const int filiereMin = 2;
  static const int filiereMax = 100;
  static const int subjectMax = 100;
  static const int sourceMax = 200;
  static const int descriptionMax = 1000;
  static const int chapterMax = 150;
  static const int originalAuthorMax = 150;
  static const int yearMin = 1990;
  static const int yearMax = 2100;

  /// Vrai si [value] est une adresse `http` ou `https` avec un hôte.
  static bool isHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null) return false;
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
  }

  /// Première erreur de saisie, ou `null` si la proposition est recevable.
  String? validate() {
    final t = title.trim();
    if (t.length < titleMin) return 'Le titre fait au moins $titleMin caractères.';
    if (t.length > titleMax) return 'Le titre fait au plus $titleMax caractères.';
    if (!isHttpUrl(url)) {
      return 'Le lien doit commencer par http:// ou https://.';
    }
    final f = filiere.trim();
    if (f.length < filiereMin) return 'Indique la filière.';
    if (f.length > filiereMax) return 'Filière trop longue.';
    if ((subject?.trim().length ?? 0) > subjectMax) return 'Matière trop longue.';
    if ((source?.trim().length ?? 0) > sourceMax) return 'Source trop longue.';
    if ((description?.trim().length ?? 0) > descriptionMax) {
      return 'Description trop longue ($descriptionMax caractères au plus).';
    }
    if ((chapter?.trim().length ?? 0) > chapterMax) return 'Chapitre trop long.';
    if ((originalAuthor?.trim().length ?? 0) > originalAuthorMax) {
      return 'Nom de l’auteur trop long.';
    }
    final y = sessionYear;
    if (y != null && (y < yearMin || y > yearMax)) {
      return 'L’année de session doit être comprise entre $yearMin et $yearMax.';
    }
    return null;
  }

  @override
  List<Object?> get props => [
        title,
        url,
        filiere,
        kind,
        subject,
        source,
        description,
        chapter,
        sessionYear,
        originalAuthor,
      ];
}
