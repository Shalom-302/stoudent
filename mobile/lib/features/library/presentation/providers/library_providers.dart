import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/library_mock_datasource.dart';
import '../../data/datasources/library_remote_datasource.dart';
import '../../data/repositories/library_repository_impl.dart';
import '../../domain/repositories/library_repository.dart';
import '../../domain/usecases/library_usecases.dart';

/// Injection de dépendances de la fonctionnalité « bibliothèque ».

final libraryRemoteDataSourceProvider =
    Provider<LibraryRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return LibraryMockDataSource();
  }
  return LibraryRemoteDataSourceImpl(ref.watch(dioProvider));
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepositoryImpl(ref.watch(libraryRemoteDataSourceProvider));
});

final getProgrammeOverviewUseCaseProvider =
    Provider<GetProgrammeOverviewUseCase>((ref) {
  return GetProgrammeOverviewUseCase(ref.watch(libraryRepositoryProvider));
});

final getProgrammeFiliereUseCaseProvider =
    Provider<GetProgrammeFiliereUseCase>((ref) {
  return GetProgrammeFiliereUseCase(ref.watch(libraryRepositoryProvider));
});

final getResourcesUseCaseProvider = Provider<GetResourcesUseCase>((ref) {
  return GetResourcesUseCase(ref.watch(libraryRepositoryProvider));
});

final openResourceUseCaseProvider = Provider<OpenResourceUseCase>((ref) {
  return OpenResourceUseCase(ref.watch(libraryRepositoryProvider));
});

final proposeResourceUseCaseProvider = Provider<ProposeResourceUseCase>((ref) {
  return ProposeResourceUseCase(ref.watch(libraryRepositoryProvider));
});

final reportResourceUseCaseProvider = Provider<ReportResourceUseCase>((ref) {
  return ReportResourceUseCase(ref.watch(libraryRepositoryProvider));
});
