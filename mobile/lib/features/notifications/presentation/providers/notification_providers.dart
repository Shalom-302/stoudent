import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/notification_mock_datasource.dart';
import '../../data/datasources/notification_remote_datasource.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/usecases/notification_usecases.dart';

/// Injection de dépendances de la fonctionnalité « notifications ».

final notificationRemoteDataSourceProvider =
    Provider<NotificationRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return NotificationMockDataSource(
      sessionUser: () => ref.read(authControllerProvider).user,
    );
  }
  return NotificationRemoteDataSourceImpl(ref.watch(dioProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(
    ref.watch(notificationRemoteDataSourceProvider),
  );
});

final getNotificationsUseCaseProvider =
    Provider<GetNotificationsUseCase>((ref) {
  return GetNotificationsUseCase(ref.watch(notificationRepositoryProvider));
});

final markNotificationsReadUseCaseProvider =
    Provider<MarkNotificationsReadUseCase>((ref) {
  return MarkNotificationsReadUseCase(
    ref.watch(notificationRepositoryProvider),
  );
});
