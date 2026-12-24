import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

/// Implémentation du dépôt des notifications.
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._remote);

  final NotificationRemoteDataSource _remote;

  @override
  Future<Either<Failure, NotificationFeed>> getNotifications() {
    return guardRepository(_remote.getNotifications);
  }

  @override
  Future<Either<Failure, Unit>> markRead(List<String> xIds) {
    return guardRepository(() async {
      await _remote.markRead(xIds);
      return unit;
    });
  }
}
