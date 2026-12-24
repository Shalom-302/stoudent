import 'package:equatable/equatable.dart';

import 'auth_user.dart';

/// Issue d'une connexion ou d'une inscription.
///
/// Soit la session est ouverte ([user]), soit le numéro reste à vérifier :
/// un code a été envoyé sur WhatsApp au [pendingPhone].
class AuthOutcome extends Equatable {
  const AuthOutcome.signedIn(AuthUser this.user) : pendingPhone = null;
  const AuthOutcome.otpRequired(String this.pendingPhone) : user = null;

  final AuthUser? user;
  final String? pendingPhone;

  @override
  List<Object?> get props => [user, pendingPhone];
}

/// Champs du formulaire d'inscription (`POST /auth/register`).
class RegisterParams extends Equatable {
  const RegisterParams({
    required this.phone,
    required this.pseudo,
    required this.password,
    required this.filiere,
    this.institution,
    this.level,
    this.isTeacher = false,
    this.whatsappOptIn = false,
  });

  final String phone;
  final String pseudo;
  final String password;
  final String filiere;
  final String? institution;
  final String? level;

  /// « Je suis professeur » : simple déclaration, sans aucun droit.
  final bool isTeacher;

  /// Accord pour recevoir les infos STOODENT sur WhatsApp (décoché par défaut).
  final bool whatsappOptIn;

  RegisterParams copyWith({String? phone}) => RegisterParams(
        phone: phone ?? this.phone,
        pseudo: pseudo,
        password: password,
        filiere: filiere,
        institution: institution,
        level: level,
        isTeacher: isTeacher,
        whatsappOptIn: whatsappOptIn,
      );

  @override
  List<Object?> get props => [
        phone,
        pseudo,
        password,
        filiere,
        institution,
        level,
        isTeacher,
        whatsappOptIn,
      ];
}
