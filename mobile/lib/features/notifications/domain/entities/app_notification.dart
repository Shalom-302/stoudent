import 'package:equatable/equatable.dart';

/// Type d'une notification (`kind` de l'API).
enum NotificationKind {
  answer('answer', 'Réponse'),
  accepted('accepted', 'Meilleure réponse'),
  endorsed('endorsed', 'Validée par un professeur'),
  thanks('thanks', 'Merci'),
  comment('comment', 'Commentaire');

  const NotificationKind(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static NotificationKind fromApi(String? value) => values.firstWhere(
        (k) => k.apiValue == value,
        orElse: () => NotificationKind.answer,
      );

  /// Phrase affichée, avec le pseudo de celui qui a agi.
  String sentence(String actor) {
    final who = actor.trim().isEmpty ? 'Quelqu’un' : actor.trim();
    switch (this) {
      case NotificationKind.answer:
        return '$who a répondu à ta question';
      case NotificationKind.accepted:
        return '$who a choisi ta réponse comme la meilleure';
      case NotificationKind.endorsed:
        return 'Un professeur a validé ta réponse';
      case NotificationKind.thanks:
        return '$who te dit merci pour ta réponse';
      case NotificationKind.comment:
        return '$who a commenté ton message';
    }
  }
}

/// Une notification : quelqu'un a réagi à une question ou une réponse du
/// membre. Elle mène toujours à une question.
class AppNotification extends Equatable {
  const AppNotification({
    required this.xId,
    required this.kind,
    required this.actor,
    required this.questionXId,
    required this.questionTitle,
    required this.isRead,
    this.createdTime,
  });

  final String xId;
  final NotificationKind kind;

  /// Pseudo de celui qui a agi.
  final String actor;
  final String questionXId;
  final String questionTitle;
  final bool isRead;
  final DateTime? createdTime;

  String get sentence => kind.sentence(actor);

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      xId: xId,
      kind: kind,
      actor: actor,
      questionXId: questionXId,
      questionTitle: questionTitle,
      isRead: isRead ?? this.isRead,
      createdTime: createdTime,
    );
  }

  @override
  List<Object?> get props =>
      [xId, kind, actor, questionXId, questionTitle, isRead, createdTime];
}

/// Réponse de `GET /community/notifications`.
class NotificationFeed extends Equatable {
  const NotificationFeed({required this.unread, required this.items});

  static const empty = NotificationFeed(unread: 0, items: []);

  /// Nombre de non lues (la pastille de l'onglet).
  final int unread;
  final List<AppNotification> items;

  /// Le fil une fois tout lu côté serveur : la pastille tombe à zéro. Les
  /// points « non lue » restent à l'écran jusqu'au prochain chargement, pour
  /// que le membre voie ce qui est nouveau.
  NotificationFeed withBadgeCleared() =>
      NotificationFeed(unread: 0, items: items);

  /// Le fil après lecture d'une seule notification.
  NotificationFeed withRead(String xId) {
    var changed = false;
    final next = [
      for (final n in items)
        if (n.xId == xId && !n.isRead)
          () {
            changed = true;
            return n.copyWith(isRead: true);
          }()
        else
          n,
    ];
    if (!changed) return this;
    return NotificationFeed(
      unread: unread > 0 ? unread - 1 : 0,
      items: next,
    );
  }

  @override
  List<Object?> get props => [unread, items];
}

/// Texte de la pastille : « 3 », « 9+ » au-delà de neuf, rien à zéro.
String? unreadBadgeLabel(int unread) {
  if (unread <= 0) return null;
  return unread > 9 ? '9+' : '$unread';
}

/// « à l’instant », « il y a 5 min », « il y a 3 h », « il y a 2 j »…
String timeAgo(DateTime? date, {DateTime? now}) {
  if (date == null) return '';
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inSeconds < 60) return 'à l’instant';
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  if (diff.inDays < 30) return 'il y a ${diff.inDays} j';
  if (diff.inDays < 365) return 'il y a ${diff.inDays ~/ 30} mois';
  final years = diff.inDays ~/ 365;
  return years == 1 ? 'il y a 1 an' : 'il y a $years ans';
}
