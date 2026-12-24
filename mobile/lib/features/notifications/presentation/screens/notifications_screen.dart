import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/app_notification.dart';
import '../controllers/notifications_controller.dart';

/// Onglet « Notifications » : qui a répondu, remercié, commenté.
///
/// L'ouverture de l'onglet marque tout comme lu : c'est la barre de
/// navigation qui appelle `openTab()` au moment où l'onglet est choisi.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);
    final hasUnreadDots =
        feed.valueOrNull?.items.any((n) => !n.isRead) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (hasUnreadDots)
            TextButton(
              onPressed: controller.markAllRead,
              child: const Text('Tout marquer comme lu'),
            ),
        ],
      ),
      body: feed.when(
        loading: () => const LoadingSpinner(),
        error: (error, _) =>
            ErrorView(error: error, onRetry: controller.refresh),
        data: (data) => RefreshIndicator(
          onRefresh: controller.refresh,
          child: data.items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 80),
                    EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'Rien pour l’instant',
                      message:
                          'Quand quelqu’un répond à ta question, c’est ici.',
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: data.items.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final notification = data.items[index];
                    return _NotificationTile(
                      notification: notification,
                      onTap: () {
                        controller.markRead(notification);
                        context.push(
                          AppRoutes.questionDetailOf(notification.questionXId),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

IconData _iconOf(NotificationKind kind) {
  switch (kind) {
    case NotificationKind.answer:
      return Icons.question_answer_outlined;
    case NotificationKind.accepted:
      return Icons.check_circle_outline_rounded;
    case NotificationKind.endorsed:
      return Icons.verified_outlined;
    case NotificationKind.thanks:
      return Icons.volunteer_activism_outlined;
    case NotificationKind.comment:
      return Icons.mode_comment_outlined;
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unread = !notification.isRead;
    return Material(
      color: unread ? AppColors.infoBg : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_iconOf(notification.kind), size: 22, color: AppColors.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.sentence,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '« ${notification.questionTitle} »',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      timeAgo(notification.createdTime),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (unread)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 6),
                  child: Semantics(
                    label: 'non lue',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
