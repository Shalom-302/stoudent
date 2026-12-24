import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/student.dart';

/// Contrat du dépôt du profil et du compte du membre connecté.
abstract interface class ProfileRepository {
  Future<Either<Failure, Student>> getMe();

  Future<Either<Failure, Student>> updateMe(ProfileUpdate update);

  /// Change le mot de passe ; renvoie le nouveau jeton d'accès (les autres
  /// appareils sont déconnectés).
  Future<Either<Failure, String>> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  /// Étape 1 du changement de numéro : envoie un code au NOUVEAU numéro.
  Future<Either<Failure, Unit>> startPhoneChange({
    required String password,
    required String phone,
  });

  /// Étape 2 : confirme avec le code reçu ; renvoie le numéro enregistré.
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  });

  Future<Either<Failure, Unit>> deleteAccount(String password);
}
