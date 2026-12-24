import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/phone.dart';
import '../entities/auth_outcome.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

const _invalidPhone = ValidationFailure(
  'Numéro invalide. Exemple : 07 00 00 00 00, ou +33 6 12 34 56 78 depuis '
  'l\'étranger.',
);

String? _phone(String input) => normalizePhone(
      input,
      defaultCountryCode: AppConstants.defaultCountryCode,
    );

/// Règle du serveur pour un nouveau mot de passe : 10 caractères au moins
/// et deux types de caractères (minuscules, majuscules, chiffres, symboles).
/// Renvoie le message d'erreur, ou `null` si le mot de passe convient.
String? passwordProblem(String password) {
  if (password.length < AppConstants.passwordMinLength) {
    return 'Mot de passe trop court : ${AppConstants.passwordMinLength} '
        'caractères au moins.';
  }
  final classes = [
    RegExp(r'[a-zà-ÿ]').hasMatch(password),
    RegExp(r'[A-ZÀ-Þ]').hasMatch(password),
    RegExp(r'\d').hasMatch(password),
    RegExp(r'[^A-Za-zÀ-ÿ0-9]').hasMatch(password),
  ].where((present) => present).length;
  if (classes < 2) {
    return 'Mélange au moins deux types de caractères : lettres, chiffres, '
        'symboles.';
  }
  return null;
}

String? _codeProblem(String code) =>
    RegExp('^\\d{${AppConstants.otpLength}}\$').hasMatch(code)
        ? null
        : 'Saisis les ${AppConstants.otpLength} chiffres du code reçu.';

/// Use Case : se connecter. Un numéro est normalisé avant l'appel ; une
/// adresse e-mail (anciens comptes) part telle quelle.
class LoginUseCase implements UseCase<AuthOutcome, LoginParams> {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthOutcome>> call(LoginParams params) async {
    final raw = params.identifier.trim();
    if (params.password.isEmpty) {
      return const Left(ValidationFailure('Saisis ton mot de passe.'));
    }
    String identifier;
    if (raw.contains('@')) {
      identifier = raw;
    } else {
      final phone = _phone(raw);
      if (phone == null) return const Left(_invalidPhone);
      identifier = phone;
    }
    return _repository.login(identifier: identifier, password: params.password);
  }
}

class LoginParams extends Equatable {
  const LoginParams({required this.identifier, required this.password});

  final String identifier;
  final String password;

  @override
  List<Object?> get props => [identifier, password];
}

/// Use Case : créer un compte. Les bornes sont celles du serveur.
class RegisterUseCase implements UseCase<AuthOutcome, RegisterParams> {
  const RegisterUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthOutcome>> call(RegisterParams params) async {
    final phone = _phone(params.phone);
    if (phone == null) return const Left(_invalidPhone);
    final pseudo = params.pseudo.trim();
    if (pseudo.length < 3 || pseudo.length > 30) {
      return const Left(
        ValidationFailure('Le pseudo fait entre 3 et 30 caractères.'),
      );
    }
    if (!RegExp(r'^[\p{L}\p{N}._-]+$', unicode: true).hasMatch(pseudo)) {
      return const Left(
        ValidationFailure(
          'Le pseudo ne peut contenir que des lettres, chiffres, « . », '
          '« _ » et « - ».',
        ),
      );
    }
    if (params.filiere.trim().length < 2) {
      return const Left(ValidationFailure('Indique ta filière.'));
    }
    final problem = passwordProblem(params.password);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.register(params.copyWith(phone: phone));
  }
}

/// Use Case : vérifier le code reçu à l'inscription et ouvrir la session.
class VerifyOtpUseCase implements UseCase<AuthUser, OtpParams> {
  const VerifyOtpUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthUser>> call(OtpParams params) async {
    final code = params.code.replaceAll(RegExp(r'\s'), '');
    final problem = _codeProblem(code);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.verifyOtp(phone: params.phone, code: code);
  }
}

class OtpParams extends Equatable {
  const OtpParams({required this.phone, required this.code});

  /// Numéro déjà normalisé.
  final String phone;
  final String code;

  @override
  List<Object?> get props => [phone, code];
}

class ResendOtpUseCase implements UseCase<Unit, String> {
  const ResendOtpUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.resendOtp(params);
}

/// Use Case : demander un code de réinitialisation. Renvoie le numéro
/// normalisé, à réutiliser pour l'étape suivante.
class ForgotPasswordUseCase implements UseCase<String, String> {
  const ForgotPasswordUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, String>> call(String params) async {
    final phone = _phone(params);
    if (phone == null) return const Left(_invalidPhone);
    final result = await _repository.forgotPassword(phone);
    return result.map((_) => phone);
  }
}

class ResetPasswordUseCase implements UseCase<Unit, ResetPasswordParams> {
  const ResetPasswordUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(ResetPasswordParams params) async {
    final code = params.code.replaceAll(RegExp(r'\s'), '');
    final codeProblem = _codeProblem(code);
    if (codeProblem != null) return Left(ValidationFailure(codeProblem));
    final problem = passwordProblem(params.newPassword);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.resetPassword(
      phone: params.phone,
      code: code,
      newPassword: params.newPassword,
    );
  }
}

class ResetPasswordParams extends Equatable {
  const ResetPasswordParams({
    required this.phone,
    required this.code,
    required this.newPassword,
  });

  final String phone;
  final String code;
  final String newPassword;

  @override
  List<Object?> get props => [phone, code, newPassword];
}

/// Use Case : relire le membre sur le serveur.
class RefreshUserUseCase implements UseCase<AuthUser, NoParams> {
  const RefreshUserUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthUser>> call(NoParams params) =>
      _repository.refreshUser();
}

/// Use Case : remplacer le jeton d'accès de la session en cours.
class ReplaceAccessTokenUseCase implements UseCase<Unit, String> {
  const ReplaceAccessTokenUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.replaceAccessToken(params);
}
