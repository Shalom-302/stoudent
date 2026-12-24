import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/notifications/data/models/notification_model.dart';
import 'package:stoudent/features/notifications/domain/entities/app_notification.dart';
import 'package:stoudent/shared/mock/mock_community.dart';
import 'package:stoudent/shared/mock/mock_profile.dart';

AppNotification _n(String xId, {bool read = false}) => AppNotification(
      xId: xId,
      kind: NotificationKind.answer,
      actor: 'Yao',
      questionXId: 'question01',
      questionTitle: 'Titre',
      isRead: read,
    );

void main() {
  test('pastille : rien à zéro, le nombre, « 9+ » au-delà de neuf', () {
    expect(unreadBadgeLabel(0), isNull);
    expect(unreadBadgeLabel(3), '3');
    expect(unreadBadgeLabel(9), '9');
    expect(unreadBadgeLabel(10), '9+');
  });

  test('une phrase par type de notification', () {
    expect(NotificationKind.answer.sentence('Yao'),
        'Yao a répondu à ta question');
    expect(NotificationKind.accepted.sentence('Aïcha'),
        'Aïcha a choisi ta réponse comme la meilleure');
    expect(NotificationKind.endorsed.sentence('Prof. Koné'),
        'Un professeur a validé ta réponse');
    expect(NotificationKind.thanks.sentence('Aïcha'),
        'Aïcha te dit merci pour ta réponse');
    expect(NotificationKind.comment.sentence('Rokia'),
        'Rokia a commenté ton message');
  });

  group('Lecture des notifications', () {
    final feed = NotificationFeed(
      unread: 2,
      items: [_n('a'), _n('b'), _n('c', read: true)],
    );

    test('ouvrir l’onglet vide la pastille mais garde les points', () {
      final opened = feed.withBadgeCleared();
      expect(opened.unread, 0);
      expect(opened.items.where((n) => !n.isRead), hasLength(2));
    });

    test('toucher une ligne non lue la marque et décompte une fois', () {
      final next = feed.withRead('a');
      expect(next.unread, 1);
      expect(next.items.first.isRead, isTrue);
      // Déjà lue, ou inconnue : rien ne change.
      expect(feed.withRead('c'), feed);
      expect(feed.withRead('zzz'), feed);
    });
  });

  test('lecture de la réponse de l’API', () {
    final feed = NotificationModel.feedFromJson({
      'unread': 1,
      'items': [
        {
          'x_id': 'notif001',
          'kind': 'thanks',
          'actor': 'Awa',
          'question_x_id': 'q0000001',
          'question_title': 'Titre',
          'is_read': false,
          'created_time': '2026-01-15T14:30:00Z',
        },
      ],
    });
    expect(feed.unread, 1);
    expect(feed.items.single.kind, NotificationKind.thanks);
    expect(feed.items.single.questionXId, 'q0000001');
    expect(feed.items.single.createdTime, isNotNull);
  });

  test('« il y a … »', () {
    final now = DateTime(2026, 6, 1, 12);
    String ago(Duration d) => timeAgo(now.subtract(d), now: now);
    expect(ago(const Duration(seconds: 20)), 'à l’instant');
    expect(ago(const Duration(minutes: 5)), 'il y a 5 min');
    expect(ago(const Duration(hours: 3)), 'il y a 3 h');
    expect(ago(const Duration(days: 2)), 'il y a 2 j');
  });

  test('jeu de démonstration : 6 notifications pour Awa, 2 non lues, tous '
      'les types, chacune sur une question existante', () {
    final community = MockCommunity();
    final profile = MockProfile(community);
    final awa = profile.notificationsOf(
      const AuthUser(id: MockProfile.awaId, phone: '2250700000001'),
    );
    expect(awa, hasLength(6));
    expect(awa.where((n) => !n.isRead), hasLength(2));
    expect(awa.map((n) => n.kind).toSet(), NotificationKind.values.toSet());
    final ids = community.questions.map((q) => q.xId).toSet();
    expect(awa.every((n) => ids.contains(n.questionXId)), isTrue);
  });
}
