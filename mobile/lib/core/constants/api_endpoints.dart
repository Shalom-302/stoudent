/// Chemins relatifs des endpoints du backend STOODENT (FastAPI, `sign/`).
///
/// Ces chemins ne contiennent PAS l'URL de base : celle-ci est ajoutée
/// automatiquement par Dio via `AppEnvironment.apiBaseUrl` (qui inclut déjà
/// le préfixe `/api/v1`). Les identifiants sont des chaînes `x_id`.
class ApiEndpoints {
  const ApiEndpoints._();

  // --- Authentification : numéro WhatsApp (ou e-mail) + mot de passe ---
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String verifyOtp = '/auth/verify-otp';
  static const String resendOtp = '/auth/resend-otp';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String refreshToken = '/auth/refresh';
  static const String currentUser = '/auth/me';
  static const String logout = '/auth/logout';

  // --- Compte ---
  static const String changePassword = '/auth/password';
  static const String phoneChangeStart = '/auth/phone/start';
  static const String phoneChangeConfirm = '/auth/phone/confirm';
  static const String deleteAccount = '/auth/delete-account';
  static const String studentMe = '/students/me';

  // --- Progression et badges ---
  static const String studentProgress = '/students/me/progress';
  static const String studentAchievements = '/students/me/achievements';

  // --- Communauté : questions, réponses ---
  static const String communityMeta = '/community/meta';
  static const String questions = '/community/questions';
  static String question(String xId) => '/community/questions/$xId';
  static String questionAnswers(String xId) =>
      '/community/questions/$xId/answers';
  static String acceptAnswer(String questionXId, String answerXId) =>
      '/community/questions/$questionXId/accept/$answerXId';
  static String shareQuestion(String xId) => '/community/questions/$xId/share';
  static String answer(String xId) => '/community/answers/$xId';
  static String thankAnswer(String xId) => '/community/answers/$xId/thanks';
  static String endorseAnswer(String xId) => '/community/answers/$xId/endorse';

  // --- Communauté : votes, « j'aime », commentaires, photos, signalements ---
  static const String votes = '/community/votes';
  static String likers(String targetType, String xId) =>
      '/community/likers/$targetType/$xId';
  static const String comments = '/community/comments';
  static String commentsOf(String targetType, String xId) =>
      '/community/comments/$targetType/$xId';
  static String comment(String xId) => '/community/comments/$xId';
  static const String uploads = '/community/uploads';
  static const String reports = '/community/reports';

  // --- Notifications ---
  static const String notifications = '/community/notifications';
  static const String notificationsRead = '/community/notifications/read';

  // --- Bibliothèque ---
  static const String libraryProgramme = '/community/library/programme';
  static const String resources = '/community/resources';
  static String openResource(String xId) => '/community/resources/$xId/open';
}
