import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/auth_outcome.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

/// Implémentation concrète du contrat [AuthRepository] — couche DATA.
///
/// Orchestre la source distante et le cache local, et traduit les
/// exceptions techniques en [Failure] via `guardRepository`.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
  })  : _remote = remote,
        _local = local;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  /// Enregistre la session, puis complète le membre (filière, niveau).
  Future<AuthUser> _open(SessionModel session) async {
    await _local.cacheSession(
      accessToken: session.accessToken,
      user: session.user,
    );
    try {
      final user = await _remote.getCurrentUser();
      await _local.cacheUser(user);
      return user;
    } catch (_) {
      // La session est ouverte : le profil complet sera relu plus tard.
      return session.user;
    }
  }

  Future<AuthOutcome> _outcome(AuthResultModel result) async {
    final session = result.session;
    if (session == null) return AuthOutcome.otpRequired(result.pendingPhone!);
    return AuthOutcome.signedIn(await _open(session));
  }

  @override
  Future<Either<Failure, AuthOutcome>> login({
    required String identifier,
    required String password,
  }) {
    return guardRepository(
      () async => _outcome(
        await _remote.login(identifier: identifier, password: password),
      ),
    );
  }

  @override
  Future<Either<Failure, AuthOutcome>> register(RegisterParams params) {
    return guardRepository(
      () async => _outcome(await _remote.register(params)),
    );
  }

  @override
  Future<Either<Failure, AuthUser>> verifyOtp({
    required String phone,
    required String code,
  }) {
    return guardRepository(
      () async => _open(await _remote.verifyOtp(phone: phone, code: code)),
    );
  }

  @override
  Future<Either<Failure, Unit>> resendOtp(String phone) {
    return guardRepository(() async {
      await _remote.resendOtp(phone);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> forgotPassword(String phone) {
    return guardRepository(() async {
      await _remote.forgotPassword(phone);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) {
    return guardRepository(() async {
      await _remote.resetPassword(
        phone: phone,
        code: code,
        newPassword: newPassword,
      );
      return unit;
    });
  }

  @override
  Future<Either<Failure, AuthUser>> refreshUser() {
    return guardRepository(() async {
      final user = await _remote.getCurrentUser();
      await _local.cacheUser(user);
      return user;
    });
  }

  @override
  Future<Either<Failure, Unit>> replaceAccessToken(String token) {
    return guardRepository(() async {
      await _local.replaceAccessToken(token);
      return unit;
    });
  }

  /// La déconnexion réussit TOUJOURS côté appareil : on prévient le serveur
  /// si possible, mais une coupure réseau ne doit pas l'empêcher.
  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _remote.logout();
    } catch (_) {
      // Sans réseau, on efface quand même la session locale.
    }
    try {
      await _local.clearSession();
      return const Right(unit);
    } catch (_) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, AuthUser?>> getCurrentUser() {
    return guardRepository(() async {
      final hasSession = await _local.hasValidSession();
      if (!hasSession) return null;
      return _local.getCachedUser();
    });
  }
}
