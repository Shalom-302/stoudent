import 'package:equatable/equatable.dart';

/// Entité métier : le membre connecté.
///
/// Réunit ce que renvoient `/auth/me` (identité, rôles) et `/students/me`
/// (filière, niveau). Rôles connus du backend : `teacher` (professeur
/// vérifié par un administrateur) et `admin`.
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.phone,
    this.xId = '',
    this.pseudo,
    this.fullName = '',
    this.email,
    this.filiere,
    this.level,
    this.roles = const [],
  });

  /// Identifiant numérique côté serveur.
  final int id;

  /// Identifiant public (`x_id`).
  final String xId;

  /// Numéro WhatsApp, chiffres au format international (`2250700000004`).
  /// Vide pour un ancien compte créé par e-mail.
  final String phone;

  /// Pseudo public, affiché sur les questions et les réponses.
  final String? pseudo;

  /// Prénom et nom, facultatifs.
  final String fullName;

  final String? email;

  /// Filière (code BTS ou saisie libre) et niveau, s'ils sont renseignés.
  final String? filiere;
  final String? level;

  /// Noms des rôles, tels que renvoyés dans `user.roles[].name`.
  final List<String> roles;

  // --- Getters de permission (miroir des règles du backend) ---
  bool get isAdmin => roles.contains('admin');
  bool get isTeacher => roles.contains('teacher');

  /// « Valider (prof) » sur une réponse : professeur vérifié ou admin.
  bool get canEndorse => isTeacher || isAdmin;

  /// Libellé du rôle le plus élevé, affichable tel quel.
  String get roleLabel {
    if (isAdmin) return 'Administrateur';
    if (isTeacher) return 'Professeur vérifié';
    return 'Membre';
  }

  /// Nom à afficher : le pseudo, sinon le nom, sinon un libellé neutre.
  String get displayName {
    final p = pseudo?.trim() ?? '';
    if (p.isNotEmpty) return p;
    return fullName.trim().isNotEmpty ? fullName.trim() : 'Membre STOODENT';
  }

  AuthUser copyWith({
    String? phone,
    String? fullName,
    String? filiere,
    String? level,
    List<String>? roles,
  }) {
    return AuthUser(
      id: id,
      xId: xId,
      phone: phone ?? this.phone,
      pseudo: pseudo,
      fullName: fullName ?? this.fullName,
      email: email,
      filiere: filiere ?? this.filiere,
      level: level ?? this.level,
      roles: roles ?? this.roles,
    );
  }

  @override
  List<Object?> get props =>
      [id, xId, phone, pseudo, fullName, email, filiere, level, roles];
}
