import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/profile/domain/entities/student.dart';
import 'mock_community.dart';

/// Profils, mots de passe et notifications de démonstration.
///
/// Tout est rangé par identifiant de compte (`AuthUser.id`) : 1 pour Awa
/// (étudiante, RIT, BTS 2), 2 pour le professeur Koné. Un compte créé
/// pendant la session reçoit un profil tiré de son inscription et un fil de
/// notifications vide.
class MockProfile {
  MockProfile(MockCommunity community) {
    _seedNotifications(community);
  }

  /// Mot de passe des comptes de démonstration (section 9 du contrat).
  static const String demoPassword = 'Stoodent2026';

  /// Code accepté pour confirmer un nouveau numéro, suggéré à l'écran.
  static const String demoCode = '123456';

  static const int awaId = 1;
  static const int teacherId = 2;

  final Map<int, Student> _students = {
    awaId: Student(
      xId: 'demo0000awa1',
      pseudo: 'Awa',
      firstname: 'Awa',
      lastname: 'Kouamé',
      phone: '2250700000001',
      bio: 'En BTS 2 RIT. J’aime les réseaux, moins les maths.',
      institution: 'Établissement de démonstration, Abidjan',
      level: 'BTS 2',
      filiere: 'RIT',
      reputation: 85,
      createdTime: DateTime(2026, 9, 14),
    ),
    teacherId: Student(
      xId: 'demo0000kone',
      pseudo: 'Prof. Koné',
      firstname: 'Ibrahima',
      lastname: 'Koné',
      phone: '2250700000002',
      bio: 'Professeur de réseaux et télécommunications.',
      institution: 'Établissement de démonstration, Abidjan',
      filiere: 'RIT',
      memberType: MemberType.teacher,
      reputation: 420,
      createdTime: DateTime(2026, 9, 2),
    ),
  };

  /// Mots de passe changés pendant la session.
  final Map<int, String> _passwords = {};

  /// Changements de numéro en attente du code : compte → nouveau numéro.
  final Map<int, String> pendingPhones = {};

  final Map<int, List<AppNotification>> _notifications = {};

  /// Comptes supprimés pendant la session.
  final Set<int> deleted = {};

  /// Le profil de [user], créé à partir de son compte s'il n'existe pas.
  Student studentOf(AuthUser user) {
    return _students.putIfAbsent(user.id, () {
      final names = user.fullName.trim().split(RegExp(r'\s+'));
      return Student(
        xId: user.xId.isEmpty ? 'demo${user.id}' : user.xId,
        pseudo: user.pseudo,
        firstname: names.first.isEmpty ? null : names.first,
        lastname: names.length > 1 ? names.skip(1).join(' ') : null,
        email: user.email,
        phone: user.phone.isEmpty ? null : user.phone,
        level: user.level,
        filiere: user.filiere,
        memberType: user.isTeacher ? MemberType.teacher : MemberType.student,
        createdTime: DateTime.now(),
      );
    });
  }

  void saveStudent(AuthUser user, Student student) =>
      _students[user.id] = student;

  /// Vrai si [password] est le mot de passe du compte. Un compte créé
  /// pendant la session (mot de passe connu de la seule authentification
  /// simulée) accepte toute saisie non vide.
  bool checkPassword(AuthUser user, String password) {
    final changed = _passwords[user.id];
    if (changed != null) return changed == password;
    if (user.id == awaId || user.id == teacherId) {
      return password == demoPassword;
    }
    return password.isNotEmpty;
  }

  void setPassword(AuthUser user, String password) =>
      _passwords[user.id] = password;

  /// Vrai si [phone] appartient déjà à un autre compte de démonstration.
  bool phoneTaken(AuthUser user, String phone) => _students.entries
      .any((entry) => entry.key != user.id && entry.value.phone == phone);

  /// Notifications du compte (liste modifiable).
  List<AppNotification> notificationsOf(AuthUser? user) {
    if (user == null) return [];
    return _notifications.putIfAbsent(user.id, () => []);
  }

  // --- Jeu de données -----------------------------------------------------

  void _seedNotifications(MockCommunity community) {
    final now = DateTime.now();
    final questions = community.questions;

    MockQuestion? where(bool Function(MockQuestion) test) {
      for (final q in questions) {
        if (test(q)) return q;
      }
      return questions.isEmpty ? null : questions.first;
    }

    // La question d'Awa qui a reçu des réponses, et celle où elle a répondu.
    final asked = where(
      (q) => q.author == MockCommunity.studentPseudo && q.answers.isNotEmpty,
    );
    final answered = where(
      (q) =>
          q.author != MockCommunity.studentPseudo &&
          q.answers.any((a) => a.author == MockCommunity.studentPseudo),
    );
    if (asked == null || answered == null) return;

    var n = 0;
    AppNotification make(
      NotificationKind kind,
      String actor,
      MockQuestion question,
      Duration ago, {
      bool read = true,
    }) {
      n++;
      return AppNotification(
        xId: 'demonotif${n.toString().padLeft(3, '0')}',
        kind: kind,
        actor: actor,
        questionXId: question.xId,
        questionTitle: question.title,
        isRead: read,
        createdTime: now.subtract(ago),
      );
    }

    // Awa : 6 notifications, une de chaque type, 2 non lues.
    _notifications[awaId] = [
      make(NotificationKind.accepted, answered.author, answered,
          const Duration(minutes: 35),
          read: false),
      make(NotificationKind.thanks, answered.author, answered,
          const Duration(hours: 1, minutes: 30),
          read: false),
      make(NotificationKind.endorsed, MockCommunity.teacherPseudo, answered,
          const Duration(hours: 3)),
      make(NotificationKind.answer, 'Oumar', asked,
          const Duration(days: 2, hours: 18)),
      make(NotificationKind.comment, 'Rokia', asked,
          const Duration(days: 2, hours: 20)),
      make(NotificationKind.answer, MockCommunity.teacherPseudo, asked,
          const Duration(days: 2, hours: 22)),
    ];

    // Prof. Koné : on le remercie et on commente sa réponse.
    _notifications[teacherId] = [
      make(NotificationKind.comment, 'Oumar', asked, const Duration(hours: 6),
          read: false),
      make(NotificationKind.thanks, MockCommunity.studentPseudo, asked,
          const Duration(days: 2, hours: 21)),
    ];
  }
}
