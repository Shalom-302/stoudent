import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';

/// Contenu du formulaire « Poser une question » / « Modifier la question ».
class QuestionDraft extends Equatable {
  const QuestionDraft({
    required this.title,
    required this.body,
    required this.filiere,
    this.subject,
    this.tags = const [],
    this.imageUrl,
  });

  final String title;
  final String body;
  final String filiere;
  final String? subject;
  final List<String> tags;

  /// Chemin renvoyé par l'envoi de la photo ; `null` = pas de photo.
  final String? imageUrl;

  /// « merise, #mcd  sql » → `[merise, mcd, sql]` : séparés par des virgules
  /// ou des espaces, sans `#`, en minuscules, sans doublon.
  static List<String> parseTags(String input) {
    final tags = <String>[];
    for (final raw in input.split(RegExp(r'[,\s]+'))) {
      final tag = raw.replaceFirst(RegExp(r'^#+'), '').trim().toLowerCase();
      if (tag.isNotEmpty && !tags.contains(tag)) tags.add(tag);
    }
    return tags;
  }

  /// Premier défaut du formulaire (bornes du serveur), ou `null` s'il est bon.
  String? get problem {
    if (title.trim().length < AppConstants.questionTitleMin) {
      return 'Le titre doit faire au moins '
          '${AppConstants.questionTitleMin} caractères.';
    }
    if (title.trim().length > AppConstants.questionTitleMax) {
      return 'Le titre fait ${AppConstants.questionTitleMax} caractères au plus.';
    }
    if (body.trim().length < AppConstants.postBodyMin) {
      return 'Détaille ta question '
          '(${AppConstants.postBodyMin} caractères minimum).';
    }
    if (body.trim().length > AppConstants.postBodyMax) {
      return 'Ta question est trop longue '
          '(${AppConstants.postBodyMax} caractères au plus).';
    }
    if (filiere.trim().length < 2) return 'Choisis une filière.';
    if (filiere.trim().length > 100) return 'Filière trop longue.';
    if ((subject?.trim().length ?? 0) > 100) return 'Matière trop longue.';
    if (tags.length > AppConstants.maxTags) {
      return '${AppConstants.maxTags} tags maximum.';
    }
    for (final tag in tags) {
      if (tag.length > AppConstants.tagMax) {
        return 'Tag trop long : « $tag » '
            '(${AppConstants.tagMax} caractères au plus).';
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [title, body, filiere, subject, tags, imageUrl];
}
