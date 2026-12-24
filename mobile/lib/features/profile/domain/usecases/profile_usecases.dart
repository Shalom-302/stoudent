import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/phone.dart';
import '../entities/password_policy.dart';
import '../entities/student.dart';
import '../repositories/profile_repository.dart';

/// Use Case : lire mon profil.
class GetMyProfileUseCase implements UseCase<Student, NoParams> {
  const GetMyProfileUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Student>> call(NoParams params) => _repository.getMe();
}

/// Use Case : modifier mon profil (bornes du serveur vérifiées avant l'envoi).
class UpdateMyProfileUseCase implements UseCase<Student, ProfileUpdate> {
  const UpdateMyProfileUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Student>> call(ProfileUpdate params) async {
    final error = params.validate();
    if (error != null) return Left(ValidationFailure(error));
    return _repository.updateMe(params);
  }
}

/// Use Case : changer le mot de passe. Renvoie le nouveau jeton d'accès.
///
/// Règles portées par le domaine : le mot de passe actuel est requis, le
/// nouveau respecte [PasswordPolicy] et diffère de l'actuel.
class ChangePasswordUseCase implements UseCase<String, ChangePasswordParams> {
  const ChangePasswordUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, String>> call(ChangePasswordParams params) async {
    if (params.oldPassword.isEmpty) {
      return const Left(ValidationFailure('Saisis ton mot de passe actuel.'));
    }
    final error = PasswordPolicy.validate(params.newPassword);
    if (error != null) return Left(ValidationFailure(error));
    if (params.newPassword == params.oldPassword) {
      return const Left(
        ValidationFailure('Le nouveau mot de passe doit être différent.'),
      );
    }
    return _repository.changePassword(
      oldPassword: params.oldPassword,
      newPassword: params.newPassword,
    );
  }
}

class ChangePasswordParams extends Equatable {
  const ChangePasswordParams({
    required this.oldPassword,
    required this.newPassword,
  });

  final String oldPassword;
  final String newPassword;

  @override
  List<Object?> get props => [oldPassword, newPassword];
}

/// Use Case : étape 1 du changement de numéro. Renvoie le numéro normalisé
/// (chiffres au format international) à reporter à l'étape 2.
class StartPhoneChangeUseCase implements UseCase<String, StartPhoneChangeParams> {
  const StartPhoneChangeUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, String>> call(StartPhoneChangeParams params) async {
    if (params.password.isEmpty) {
      return const Left(ValidationFailure('Saisis ton mot de passe actuel.'));
    }
    final phone = normalizePhone(
      params.phone,
      defaultCountryCode: AppConstants.defaultCountryCode,
    );
    if (phone == null) {
      return const Left(ValidationFailure('Entre un numéro WhatsApp valide.'));
    }
    final result = await _repository.startPhoneChange(
      password: params.password,
      phone: phone,
    );
    return result.map((_) => phone);
  }
}

class StartPhoneChangeParams extends Equatable {
  const StartPhoneChangeParams({required this.password, required this.phone});

  final String password;
  final String phone;

  @override
  List<Object?> get props => [password, phone];
}

/// Use Case : étape 2 du changement de numéro. Renvoie le numéro enregistré.
class ConfirmPhoneChangeUseCase
    implements UseCase<String, ConfirmPhoneChangeParams> {
  const ConfirmPhoneChangeUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, String>> call(ConfirmPhoneChangeParams params) async {
    final code = params.code.trim();
    if (!RegExp('^\\d{${AppConstants.otpLength}}\$').hasMatch(code)) {
      return const Left(
        ValidationFailure(
          'Le code reçu sur WhatsApp fait ${AppConstants.otpLength} chiffres.',
        ),
      );
    }
    return _repository.confirmPhoneChange(phone: params.phone, code: code);
  }
}

class ConfirmPhoneChangeParams extends Equatable {
  const ConfirmPhoneChangeParams({required this.phone, required this.code});

  final String phone;
  final String code;

  @override
  List<Object?> get props => [phone, code];
}

/// Use Case : supprimer mon compte (paramètre : le mot de passe).
class DeleteAccountUseCase implements UseCase<Unit, String> {
  const DeleteAccountUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) async {
    if (params.isEmpty) {
      return const Left(ValidationFailure('Saisis ton mot de passe.'));
    }
    return _repository.deleteAccount(params);
  }
}
