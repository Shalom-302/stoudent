import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/auth_outcome.dart';
import '../entities/auth_user.dart';

/// Contrat du dépôt d'authentification — couche DOMAIN.
///
/// Connexion par numéro WhatsApp (ou e-mail) et mot de passe. Le code
/// WhatsApp vérifie le numéro à l'inscription et sert à réinitialiser le
/// mot de passe.
abstract interface class AuthRepository {
  /// [identifier] : numéro normalisé, ou e-mail d'un ancien compte.
  Future<Either<Failure, AuthOutcome>> login({
    required String identifier,
    required String password,
  });

  Future<Either<Failure, AuthOutcome>> register(RegisterParams params);

  /// Vérifie le code d'inscription : ouvre la session et la persiste.
  Future<Either<Failure, AuthUser>> verifyOtp({
    required String phone,
    required String code,
  });

  Future<Either<Failure, Unit>> resendOtp(String phone);

  /// Fait envoyer un code de réinitialisation (même réponse que le numéro
  /// ait un compte ou non).
  Future<Either<Failure, Unit>> forgotPassword(String phone);

  Future<Either<Failure, Unit>> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  });

  /// Relit le membre sur le serveur (rôles, filière, numéro à jour).
  Future<Either<Failure, AuthUser>> refreshUser();

  /// Remplace le jeton d'accès (après un changement de mot de passe).
  Future<Either<Failure, Unit>> replaceAccessToken(String token);

  /// Déconnecte et efface la session locale.
  Future<Either<Failure, Unit>> logout();

  /// Membre de la session enregistrée sur l'appareil ; `Right(null)` =
  /// aucune session.
  Future<Either<Failure, AuthUser?>> getCurrentUser();
}
