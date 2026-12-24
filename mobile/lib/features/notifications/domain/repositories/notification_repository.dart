import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/app_notification.dart';

/// Contrat du dépôt des notifications.
abstract interface class NotificationRepository {
  Future<Either<Failure, NotificationFeed>> getNotifications();

  /// Marque comme lues les notifications [xIds] ; liste vide = toutes.
  Future<Either<Failure, Unit>> markRead(List<String> xIds);
}
