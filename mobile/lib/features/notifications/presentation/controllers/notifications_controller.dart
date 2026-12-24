import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/app_notification.dart';
import '../providers/notification_providers.dart';

/// Contrôleur du fil des notifications.
///
/// Recharge de lui-même toutes les minutes (comme le site) : sur une
/// entraide où les réponses arrivent en quelques minutes, cela suffit à
/// tenir la pastille de l'onglet à jour. Repart de zéro quand le compte
/// connecté change.
class NotificationsController extends AsyncNotifier<NotificationFeed> {
  static const Duration pollInterval = Duration(minutes: 1);

  @override
  Future<NotificationFeed> build() async {
    final userId =
        ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (userId == null) return NotificationFeed.empty;

    final timer = Timer.periodic(pollInterval, (_) => refresh());
    ref.onDispose(timer.cancel);

    return _fetch();
  }

  Future<NotificationFeed> _fetch() async {
    final result =
        await ref.read(getNotificationsUseCaseProvider).call(const NoParams());
    return result.match((failure) => throw failure, (feed) => feed);
  }

  /// Recharge sans repasser par l'état « chargement ». Un échec garde le
  /// fil déjà affiché (s'il y en a un).
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_fetch);
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  /// Ouvrir l'onglet, c'est lire : tout est marqué comme lu sur le serveur
  /// et la pastille tombe à zéro. Les points des lignes restent jusqu'au
  /// prochain chargement.
  Future<void> openTab() async {
    await refresh();
    final feed = state.valueOrNull;
    if (feed == null || feed.unread <= 0) return;
    final result =
        await ref.read(markNotificationsReadUseCaseProvider).call(const []);
    if (result.isRight()) {
      state = AsyncData((state.valueOrNull ?? feed).withBadgeCleared());
    }
  }

  /// « Tout marquer comme lu » : comme [openTab], et les points s'effacent.
  Future<void> markAllRead() async {
    final result =
        await ref.read(markNotificationsReadUseCaseProvider).call(const []);
    if (result.isRight()) await refresh();
  }

  /// Toucher une ligne non lue la marque comme lue.
  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    final feed = state.valueOrNull;
    if (feed != null) state = AsyncData(feed.withRead(notification.xId));
    await ref
        .read(markNotificationsReadUseCaseProvider)
        .call([notification.xId]);
  }
}

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, NotificationFeed>(
  NotificationsController.new,
);

/// Nombre de notifications non lues : la pastille de l'onglet, observée par
/// la barre de navigation. Zéro tant que le fil n'est pas chargé.
final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsControllerProvider).valueOrNull?.unread ?? 0;
});
