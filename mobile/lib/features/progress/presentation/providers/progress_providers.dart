import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/progress_mock_datasource.dart';
import '../../data/datasources/progress_remote_datasource.dart';
import '../../data/repositories/progress_repository_impl.dart';
import '../../domain/repositories/progress_repository.dart';
import '../../domain/usecases/progress_usecases.dart';

/// Injection de dépendances de la fonctionnalité « progress ».

final progressRemoteDataSourceProvider =
    Provider<ProgressRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return ProgressMockDataSource(
      sessionUser: () => ref.read(authControllerProvider).user,
    );
  }
  return ProgressRemoteDataSourceImpl(ref.watch(dioProvider));
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepositoryImpl(ref.watch(progressRemoteDataSourceProvider));
});

final getProgressUseCaseProvider = Provider<GetProgressUseCase>((ref) {
  return GetProgressUseCase(ref.watch(progressRepositoryProvider));
});

final getAchievementsUseCaseProvider = Provider<GetAchievementsUseCase>((ref) {
  return GetAchievementsUseCase(ref.watch(progressRepositoryProvider));
});

final getProgressOverviewUseCaseProvider =
    Provider<GetProgressOverviewUseCase>((ref) {
  return GetProgressOverviewUseCase(ref.watch(progressRepositoryProvider));
});
