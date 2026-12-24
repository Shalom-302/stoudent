import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/controllers/auth_state.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/community/presentation/screens/ask_question_screen.dart';
import '../../features/community/presentation/screens/edit_question_screen.dart';
import '../../features/community/presentation/screens/question_detail_screen.dart';
import '../../features/library/domain/entities/library.dart';
import '../../features/library/presentation/screens/documents_screen.dart';
import '../../features/library/presentation/screens/filiere_screen.dart';
import '../../features/library/presentation/screens/propose_resource_screen.dart';
import '../../features/navigation/navigation_container.dart';
import '../../features/plus/presentation/screens/plus_screen.dart';
import '../../features/profile/presentation/screens/account_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/progress/presentation/screens/progress_screen.dart';
import 'app_routes.dart';

/// Pont entre Riverpod et GoRouter.
///
/// GoRouter sait se rafraîchir quand un [Listenable] le notifie. On écoute
/// donc l'état d'authentification : à chaque changement, on appelle
/// `notifyListeners()`, ce qui force GoRouter à ré-évaluer `redirect`
/// (par exemple juste après une connexion réussie).
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }
}

/// Le routeur de l'application, exposé comme un provider.
///
/// La fonction `redirect` est le véritable « portail » de l'app : elle est
/// rejouée à chaque navigation et décide, selon le statut d'authentification,
/// où l'utilisateur a le droit d'aller.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      final onSplash = location == AppRoutes.splash;
      final onAuthFlow = location == AppRoutes.welcome ||
          location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.forgotPassword;

      // Statut encore inconnu : on reste sur le splash le temps du contrôle.
      if (auth.status == AuthStatus.unknown) {
        return onSplash ? null : AppRoutes.splash;
      }

      // Non connecté : seul le tunnel d'authentification est autorisé.
      if (auth.status == AuthStatus.unauthenticated) {
        return onAuthFlow ? null : AppRoutes.welcome;
      }

      // Connecté : on interdit le splash et le tunnel d'auth.
      if (onSplash || onAuthFlow) return AppRoutes.home;

      // Routes réservées à un rôle : les refuser ICI, par exemple
      // if (location == AppRoutes.xxx && !(auth.user?.isXxx ?? false)) {
      //   return AppRoutes.home;
      // }

      // `null` = aucune redirection, on laisse passer.
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const NavigationContainer(),
      ),
      // --- Communauté (`/questions/ask` AVANT `/questions/:xId`) ---
      GoRoute(
        path: AppRoutes.askQuestion,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return AskQuestionScreen(
            title: query['title'],
            filiere: query['filiere'],
            subject: query['subject'],
            openCamera: query['camera'] == '1',
          );
        },
      ),
      GoRoute(
        path: AppRoutes.questionDetail,
        builder: (context, state) =>
            QuestionDetailScreen(xId: state.pathParameters['xId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.editQuestion,
        builder: (context, state) =>
            EditQuestionScreen(xId: state.pathParameters['xId'] ?? ''),
      ),
      // --- Bibliothèque (`/library/propose` AVANT `/library/:code`) ---
      GoRoute(
        path: AppRoutes.proposeResource,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final kind = query['kind'];
          return ProposeResourceScreen(
            initialFiliere: query['filiere'],
            initialSubject: query['subject'],
            initialKind: kind == null ? null : ResourceKind.fromApi(kind),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.libraryFiliere,
        builder: (context, state) =>
            FiliereScreen(code: state.pathParameters['code'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.libraryDocuments,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return DocumentsScreen(
            code: state.pathParameters['code'] ?? '',
            epreuve: query['epreuve'],
            other: query['other'] == '1',
          );
        },
      ),
      // --- Profil ---
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (context, state) => const AccountScreen(),
      ),
      // --- Progression, abonnement ---
      GoRoute(
        path: AppRoutes.progress,
        builder: (context, state) => const ProgressScreen(),
      ),
      GoRoute(
        path: AppRoutes.plus,
        builder: (context, state) => const PlusScreen(),
      ),
      // Une GoRoute par écran plein (détail, formulaire) du domaine.
      // L'identifiant d'URL est un entier :
      // int.tryParse(state.pathParameters['id'] ?? '') ?? -1
    ],
  );
});
