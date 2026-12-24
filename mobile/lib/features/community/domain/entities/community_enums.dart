/// Tri du fil des questions.
enum QuestionSort {
  recent('recent', 'Récentes'),
  votes('votes', 'Mieux notées'),
  active('active', 'Actives'),
  unanswered('unanswered', 'Sans réponse');

  const QuestionSort(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static QuestionSort fromApi(String? value) => values.firstWhere(
        (s) => s.apiValue == value,
        orElse: () => QuestionSort.recent,
      );
}

/// Cible d'un vote, d'un commentaire, d'une liste de « j'aime ».
enum PostType {
  question('question', 'Question'),
  answer('answer', 'Réponse');

  const PostType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PostType fromApi(String? value) => values.firstWhere(
        (t) => t.apiValue == value,
        orElse: () => PostType.question,
      );
}

/// Cible d'un signalement.
enum ReportTarget {
  question('question', 'Question'),
  answer('answer', 'Réponse'),
  resource('resource', 'Document'),
  comment('comment', 'Commentaire');

  const ReportTarget(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportTarget fromApi(String? value) => values.firstWhere(
        (t) => t.apiValue == value,
        orElse: () => ReportTarget.question,
      );
}

/// Motif d'un signalement.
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

  /// « Lien cassé » et « Je suis l'auteur » ne concernent qu'un document.
  bool isOfferedFor(ReportTarget target) {
    if (this == brokenLink || this == copyright) {
      return target == ReportTarget.resource;
    }
    return true;
  }

  /// Motifs proposés pour [target], dans l'ordre d'affichage.
  static List<ReportReason> offeredFor(ReportTarget target) =>
      values.where((r) => r.isOfferedFor(target)).toList();
}
