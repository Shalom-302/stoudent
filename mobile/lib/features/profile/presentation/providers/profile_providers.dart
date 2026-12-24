import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/profile_mock_datasource.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/usecases/profile_usecases.dart';

/// Injection de dépendances de la fonctionnalité « profil et compte ».

final profileRemoteDataSourceProvider =
    Provider<ProfileRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return ProfileMockDataSource(
      sessionUser: () => ref.read(authControllerProvider).user,
    );
  }
  return ProfileRemoteDataSourceImpl(ref.watch(dioProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(ref.watch(profileRemoteDataSourceProvider));
});

final getMyProfileUseCaseProvider = Provider<GetMyProfileUseCase>((ref) {
  return GetMyProfileUseCase(ref.watch(profileRepositoryProvider));
});

final updateMyProfileUseCaseProvider = Provider<UpdateMyProfileUseCase>((ref) {
  return UpdateMyProfileUseCase(ref.watch(profileRepositoryProvider));
});

final changePasswordUseCaseProvider = Provider<ChangePasswordUseCase>((ref) {
  return ChangePasswordUseCase(ref.watch(profileRepositoryProvider));
});

final startPhoneChangeUseCaseProvider =
    Provider<StartPhoneChangeUseCase>((ref) {
  return StartPhoneChangeUseCase(ref.watch(profileRepositoryProvider));
});

final confirmPhoneChangeUseCaseProvider =
    Provider<ConfirmPhoneChangeUseCase>((ref) {
  return ConfirmPhoneChangeUseCase(ref.watch(profileRepositoryProvider));
});

final deleteAccountUseCaseProvider = Provider<DeleteAccountUseCase>((ref) {
  return DeleteAccountUseCase(ref.watch(profileRepositoryProvider));
});
