/// Chemins de navigation de l'application (go_router).
///
/// Les identifiants d'URL sont les `x_id` de l'API (des chaînes).
class AppRoutes {
  const AppRoutes._();

  // --- Tunnel d'authentification ---
  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  /// Les cinq onglets (Accueil, Questions, Bibliothèque, Notifications,
  /// Profil). L'onglet ouvert est tenu par `navigationTabProvider`.
  static const String home = '/home';

  // --- Communauté ---
  /// Déclarée AVANT `/questions/:xId` dans le routeur.
  static const String askQuestion = '/questions/ask';
  static const String questionDetail = '/questions/:xId';
  static String questionDetailOf(String xId) => '/questions/$xId';
  static const String editQuestion = '/questions/:xId/edit';
  static String editQuestionOf(String xId) => '/questions/$xId/edit';

  /// Formulaire prérempli (depuis une fiche de la bibliothèque). [camera] :
  /// l'appareil photo s'ouvre dès l'arrivée (« Photographier mon exercice »).
  static String askQuestionWith({
    String? title,
    String? filiere,
    String? subject,
    bool camera = false,
  }) {
    final query = <String, String>{
      if (camera) 'camera': '1',
      if (title != null && title.isNotEmpty) 'title': title,
      if (filiere != null && filiere.isNotEmpty) 'filiere': filiere,
      if (subject != null && subject.isNotEmpty) 'subject': subject,
    };
    return Uri(path: askQuestion, queryParameters: query.isEmpty ? null : query)
        .toString();
  }

  // --- Bibliothèque ---
  /// Déclarée AVANT `/library/:code` dans le routeur.
  static const String proposeResource = '/library/propose';
  static const String libraryFiliere = '/library/:code';
  static String libraryFiliereOf(String code) =>
      '/library/${Uri.encodeComponent(code)}';
  static const String libraryDocuments = '/library/:code/documents';

  /// [epreuve] : documents d'une épreuve ; [other] : ceux rattachés à aucune.
  static String libraryDocumentsOf(
    String code, {
    String? epreuve,
    bool other = false,
  }) {
    return Uri(
      path: '/library/${Uri.encodeComponent(code)}/documents',
      queryParameters: {
        if (epreuve != null) 'epreuve': epreuve,
        if (other) 'other': '1',
      },
    ).toString();
  }

  // --- Profil ---
  static const String editProfile = '/profile/edit';
  static const String account = '/profile/account';

  // --- Progression, abonnement ---
  static const String progress = '/progress';
  static const String plus = '/plus';
}
