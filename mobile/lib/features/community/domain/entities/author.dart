import 'package:equatable/equatable.dart';

/// Auteur d'une question, d'une réponse ou d'un commentaire.
class Author extends Equatable {
  const Author({
    required this.pseudo,
    this.filiere,
    this.level,
    this.reputation = 0,
    this.isTeacher = false,
  });

  final String pseudo;
  final String? filiere;
  final String? level;

  /// Points gagnés : +5 par « Utile » sur une question, +10 sur une réponse,
  /// +15 pour une meilleure réponse, +2 par « Merci » (calcul du serveur).
  final int reputation;

  /// Professeur vérifié par un administrateur.
  final bool isTeacher;

  /// « RIT · BTS 2 », ou `null` si rien n'est renseigné.
  String? get studyLine {
    final parts = [filiere, level]
        .where((p) => p != null && p.trim().isNotEmpty)
        .cast<String>();
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  List<Object?> get props => [pseudo, filiere, level, reputation, isTeacher];
}
