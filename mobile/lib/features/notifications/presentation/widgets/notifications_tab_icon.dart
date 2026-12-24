import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/app_notification.dart';
import '../controllers/notifications_controller.dart';

/// Icône de l'onglet « Notifications », avec la pastille du nombre de non
/// lues (« 9+ » au-delà de neuf).
class NotificationsTabIcon extends ConsumerWidget {
  const NotificationsTabIcon({super.key, this.selected = false});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final label = unreadBadgeLabel(unread);
    final icon = Icon(
      selected
          ? Icons.notifications_rounded
          : Icons.notifications_none_rounded,
    );
    if (label == null) return icon;
    return Badge(
      label: Text(label),
      backgroundColor: AppColors.error,
      textColor: AppColors.surface,
      child: Semantics(
        label: unread > 1 ? '$unread non lues' : '1 non lue',
        child: icon,
      ),
    );
  }
}
