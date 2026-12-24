import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/auth_local_data_source.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/datasources/auth_remote_data_source_mock.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/auth_usecases.dart';

/// Câblage (injection de dépendances) de la feature Auth.
///
/// Chaque provider sait fabriquer une brique et la connecter à celles dont
/// elle dépend. On reconstitue ainsi la chaîne complète :
///   datasource → repository → use case → contrôleur → écran.
///
/// Avantage : pour un test, il suffit de remplacer un provider par une
/// version factice (`overrideWith`) sans toucher au reste.

// ---------------------------------------------------------------------------
// Couche DATA
// ---------------------------------------------------------------------------

/// Source distante : vraie implémentation HTTP, ou mock selon l'environnement.
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return AuthRemoteDataSourceMock();
  }
  return AuthRemoteDataSourceImpl(ref.watch(dioProvider));
});

/// Source locale : session persistée dans le stockage sécurisé.
final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  return AuthLocalDataSourceImpl(ref.watch(secureStorageServiceProvider));
});

/// Le repository concret, exposé sous son type abstrait [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remote: ref.watch(authRemoteDataSourceProvider),
    local: ref.watch(authLocalDataSourceProvider),
  );
});

// ---------------------------------------------------------------------------
// Couche DOMAIN (Use Cases)
// ---------------------------------------------------------------------------

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final registerUseCaseProvider = Provider<RegisterUseCase>((ref) {
  return RegisterUseCase(ref.watch(authRepositoryProvider));
});

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>((ref) {
  return VerifyOtpUseCase(ref.watch(authRepositoryProvider));
});

final resendOtpUseCaseProvider = Provider<ResendOtpUseCase>((ref) {
  return ResendOtpUseCase(ref.watch(authRepositoryProvider));
});

final forgotPasswordUseCaseProvider = Provider<ForgotPasswordUseCase>((ref) {
  return ForgotPasswordUseCase(ref.watch(authRepositoryProvider));
});

final resetPasswordUseCaseProvider = Provider<ResetPasswordUseCase>((ref) {
  return ResetPasswordUseCase(ref.watch(authRepositoryProvider));
});

final refreshUserUseCaseProvider = Provider<RefreshUserUseCase>((ref) {
  return RefreshUserUseCase(ref.watch(authRepositoryProvider));
});

final replaceAccessTokenUseCaseProvider = Provider<ReplaceAccessTokenUseCase>((ref) {
  return ReplaceAccessTokenUseCase(ref.watch(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((ref) {
  return LogoutUseCase(ref.watch(authRepositoryProvider));
});

final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>((ref) {
  return GetCurrentUserUseCase(ref.watch(authRepositoryProvider));
});
