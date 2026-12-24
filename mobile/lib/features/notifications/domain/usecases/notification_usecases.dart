import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

/// Use Case : le fil des notifications et le nombre de non lues.
class GetNotificationsUseCase implements UseCase<NotificationFeed, NoParams> {
  const GetNotificationsUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Either<Failure, NotificationFeed>> call(NoParams params) {
    return _repository.getNotifications();
  }
}

/// Use Case : marquer des notifications comme lues (liste vide = toutes).
class MarkNotificationsReadUseCase implements UseCase<Unit, List<String>> {
  const MarkNotificationsReadUseCase(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(List<String> params) {
    return _repository.markRead(params);
  }
}
