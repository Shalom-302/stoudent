import '../../../../shared/mock/mock_store.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/app_notification.dart';
import 'notification_remote_datasource.dart';

/// Implémentation SIMULÉE : lit et modifie les notifications du [MockStore].
class NotificationMockDataSource implements NotificationRemoteDataSource {
  NotificationMockDataSource({AuthUser? Function()? sessionUser})
      : _sessionUser = sessionUser;

  /// Le membre de la session ouverte. Après un redémarrage, le magasin en
  /// mémoire est vide alors que la session, elle, vient de l'appareil.
  final AuthUser? Function()? _sessionUser;

  final MockStore _store = MockStore.instance;

  List<AppNotification> get _mine => _store.profile
      .notificationsOf(_store.currentUser ?? _sessionUser?.call());

  @override
  Future<NotificationFeed> getNotifications() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final items = [..._mine]..sort(
        (a, b) => (b.createdTime ?? DateTime(2000))
            .compareTo(a.createdTime ?? DateTime(2000)),
      );
    return NotificationFeed(
      unread: items.where((n) => !n.isRead).length,
      items: items,
    );
  }

  @override
  Future<void> markRead(List<String> xIds) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final list = _mine;
    for (var i = 0; i < list.length; i++) {
      if (xIds.isEmpty || xIds.contains(list[i].xId)) {
        list[i] = list[i].copyWith(isRead: true);
      }
    }
  }
}
