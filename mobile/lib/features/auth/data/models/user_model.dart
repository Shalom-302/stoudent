import '../../domain/entities/auth_user.dart';

/// *Model* (DTO) du membre connecté : toute la connaissance du format JSON
/// du backend reste confinée ici.
class UserModel extends AuthUser {
  const UserModel({
    required super.id,
    required super.phone,
    super.xId,
    super.pseudo,
    super.fullName,
    super.email,
    super.filiere,
    super.level,
    super.roles,
  });

  factory UserModel.fromEntity(AuthUser user) => UserModel(
        id: user.id,
        xId: user.xId,
        phone: user.phone,
        pseudo: user.pseudo,
        fullName: user.fullName,
        email: user.email,
        filiere: user.filiere,
        level: user.level,
        roles: user.roles,
      );

  /// Lit le JSON de `/auth/me` (ou `user` d'une connexion). [student] est
  /// la réponse de `/students/me`, qui porte la filière et le niveau.
  factory UserModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? student,
  }) {
    final first = (json['firstname'] as String?)?.trim() ?? '';
    final last = (json['lastname'] as String?)?.trim() ?? '';
    final rawId = json['id'];
    String? text(dynamic value) {
      final s = value is String ? value.trim() : '';
      return s.isEmpty ? null : s;
    }

    return UserModel(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
      xId: (json['x_id'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      pseudo: text(json['pseudo']),
      fullName: '$first $last'.trim(),
      email: text(json['email']),
      filiere: text(student?['filiere'] ?? json['filiere']),
      level: text(student?['level'] ?? json['level']),
      roles: parseRoles(json['roles']),
    );
  }

  /// Lit la liste des rôles, tolérante sur la forme : `[{"name": "admin"}]`
  /// (forme normale) ou `["admin"]`.
  static List<String> parseRoles(dynamic raw) {
    if (raw is! List) return const [];
    final roles = <String>[];
    for (final item in raw) {
      final name = item is Map ? item['name'] : item;
      if (name is! String) continue;
      final clean = name.trim().toLowerCase();
      if (clean.isNotEmpty && !roles.contains(clean)) roles.add(clean);
    }
    return roles;
  }

  /// Format du cache local : `fromJson(toJson())` redonne le même membre.
  Map<String, dynamic> toJson() => {
        'id': id,
        'x_id': xId,
        'phone': phone,
        'pseudo': pseudo,
        'firstname': fullName,
        'email': email,
        'filiere': filiere,
        'level': level,
        'roles': [
          for (final role in roles) {'name': role},
        ],
      };
}

/// Réponse d'une connexion réussie : le jeton d'accès et le membre. Le
/// jeton de rafraîchissement, lui, arrive dans un cookie que
/// l'`AuthInterceptor` enregistre.
class SessionModel {
  const SessionModel({required this.accessToken, required this.user});

  final String accessToken;
  final UserModel user;
}

/// Réponse de `login` / `register` : une session, ou un numéro à vérifier.
class AuthResultModel {
  const AuthResultModel.session(SessionModel this.session)
      : pendingPhone = null;
  const AuthResultModel.otpRequired(String this.pendingPhone) : session = null;

  final SessionModel? session;
  final String? pendingPhone;
}
