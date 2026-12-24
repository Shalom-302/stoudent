import '../../../../core/utils/api_date.dart';
import '../../domain/entities/app_notification.dart';

/// Lecture JSON des notifications.
class NotificationModel {
  const NotificationModel._();

  static AppNotification fromJson(Map<String, dynamic> json) {
    return AppNotification(
      xId: '${json['x_id'] ?? ''}',
      kind: NotificationKind.fromApi(json['kind'] as String?),
      actor: '${json['actor'] ?? ''}',
      questionXId: '${json['question_x_id'] ?? ''}',
      questionTitle: '${json['question_title'] ?? ''}',
      isRead: json['is_read'] == true,
      createdTime: parseApiDate(json['created_time']),
    );
  }

  /// `{unread, items}` → fil des notifications.
  static NotificationFeed feedFromJson(dynamic json) {
    final data =
        json is Map ? json.cast<String, dynamic>() : <String, dynamic>{};
    final items = data['items'] is List ? data['items'] as List : const [];
    final unread = data['unread'];
    return NotificationFeed(
      unread: unread is num ? unread.toInt() : 0,
      items: [
        for (final raw in items)
          if (raw is Map) fromJson(raw.cast<String, dynamic>()),
      ],
    );
  }
}
