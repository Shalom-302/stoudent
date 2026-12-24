import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stoudent/core/routing/app_routes.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_state.dart';
import 'package:stoudent/features/community/presentation/screens/ask_question_screen.dart';
import 'package:stoudent/features/library/presentation/screens/filiere_screen.dart';
import 'package:stoudent/features/navigation/navigation_container.dart';
import 'package:stoudent/features/navigation/navigation_tab.dart';
import 'package:stoudent/features/plus/presentation/screens/plus_screen.dart';
import 'package:stoudent/features/profile/presentation/screens/profile_screen.dart';
import 'package:stoudent/features/progress/presentation/screens/progress_screen.dart';
import 'package:stoudent/shared/mock/mock_community.dart';
import 'package:stoudent/shared/mock/mock_library.dart';
import 'package:stoudent/shared/mock/mock_profile.dart';
import 'package:stoudent/shared/mock/mock_progress.dart';
import 'package:stoudent/shared/mock/mock_store.dart';

/// Parcours hors ligne (mode démonstration) de l'accueil, de la progression
/// et de STOODENT+, sur un écran de 320 px de large : aucun débordement.

const _awa = AuthUser(
  id: MockProfile.awaId,
  xId: 'demo0000awa1',
  phone: '2250700000001',
  pseudo: 'Awa',
  filiere: 'RIT',
  level: 'BTS 2',
);

const _newcomer = AuthUser(
  id: 77,
  xId: 'demo0000new1',
  phone: '2250700000077',
  pseudo: 'Nouveau',
);

AuthUser _session = _awa;

class _FakeAuth extends AuthController {
  @override
  AuthState build() =>
      AuthState(status: AuthStatus.authenticated, user: _session);

  @override
  Future<void> refreshUser() async {}
}

GoRouter _router(String initial) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const NavigationContainer(),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
        path: AppRoutes.askQuestion,
        builder: (_, state) => AskQuestionScreen(
          openCamera: state.uri.queryParameters['camera'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.questionDetail,
        builder: (_, state) =>
            Scaffold(body: Text('Question ${state.pathParameters['xId']}')),
      ),
      GoRoute(
        path: AppRoutes.libraryFiliere,
        builder: (_, state) =>
            FiliereScreen(code: state.pathParameters['code'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.progress,
        builder: (_, __) => const ProgressScreen(),
      ),
      GoRoute(path: AppRoutes.plus, builder: (_, __) => const PlusScreen()),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (_, __) => const Scaffold(body: Text('Modifier')),
      ),
    ],
  );
}

late ProviderContainer _container;

Future<void> _open(
  WidgetTester tester,
  String location, {
  double height = 4000,
}) async {
  await tester.binding.setSurfaceSize(Size(320, height));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  _container = ProviderContainer(
    overrides: [authControllerProvider.overrideWith(_FakeAuth.new)],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: _container,
      child: MaterialApp.router(routerConfig: _router(location)),
    ),
  );
  await _settle(tester);
}

/// Laisse passer les délais des sources simulées et les animations.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Démonte l'application : le minuteur des notifications s'arrête.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  _container.dispose();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() {
    _session = _awa;
    final store = MockStore.instance;
    store.community = MockCommunity();
    store.library = MockLibrary();
    store.profile = MockProfile(store.community);
    store.progress = MockProgress();
    store.currentUser = _awa;
  });

  testWidgets('Accueil : salut, bouton photo, progression, questions, liens',
      (tester) async {
    await _open(tester, AppRoutes.home);

    // Premier onglet : Accueil, devant Questions.
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(5));
    expect(bar.selectedIndex, 0);
    expect(find.text('Accueil'), findsOneWidget);

    expect(find.text('Salut Awa'), findsOneWidget);
    expect(find.text('BTS 2'), findsOneWidget);
    expect(find.text('Photographier mon exercice'), findsOneWidget);

    // Résumé de progression : réputation du profil, niveau, badges.
    expect(find.text('Ma progression'), findsOneWidget);
    expect(find.text('85'), findsOneWidget);
    expect(find.text('2 / 8'), findsOneWidget);

    // Questions sans réponse de la filière d'Awa (RIT), 3 au plus.
    expect(find.text('Questions sans réponse dans ta filière'), findsOneWidget);
    final unanswered = MockStore.instance.community.questions
        .where((q) => q.filiere == 'RIT' && q.answers.isEmpty)
        .toList();
    expect(unanswered, isNotEmpty);
    expect(find.text(unanswered.first.title), findsOneWidget);

    expect(find.text('Bibliothèque RIT'), findsOneWidget);
    expect(find.text('STOODENT+'), findsOneWidget);

    // Une question sans réponse s'ouvre.
    await tester.tap(find.text(unanswered.first.title));
    await _settle(tester);
    expect(find.text('Question ${unanswered.first.xId}'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Accueil : « Tout voir » ouvre le fil filtré', (tester) async {
    await _open(tester, AppRoutes.home);
    await tester.tap(find.text('Tout voir'));
    await _settle(tester);
    expect(_container.read(navigationTabProvider), AppTab.questions);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
    await _close(tester);
  });

  testWidgets('Accueil : la bibliothèque de ma filière', (tester) async {
    await _open(tester, AppRoutes.home);
    await tester.tap(find.text('Bibliothèque RIT'));
    await _settle(tester);
    expect(find.byType(FiliereScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Accueil : le bouton photo ouvre le formulaire, appareil lancé',
      (tester) async {
    // L'appareil photo est simulé : on note la demande et on la refuse.
    final calls = <MethodCall>[];
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call);
      throw PlatformException(code: 'camera_access_denied');
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await _open(tester, AppRoutes.home, height: 640);
    await tester.tap(find.text('Photographier mon exercice'));
    await _settle(tester);
    expect(find.byType(AskQuestionScreen), findsOneWidget);
    // source 0 = appareil photo, sans passer par le choix de la source.
    expect(calls.single.method, 'pickImage');
    expect((calls.single.arguments as Map)['source'], 0);
    expect(find.textContaining('Appareil photo indisponible'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Accueil d’un nouveau compte : sans filière, rien d’inventé',
      (tester) async {
    _session = _newcomer;
    MockStore.instance.currentUser = _newcomer;
    await _open(tester, AppRoutes.home);

    expect(find.text('Salut Nouveau'), findsOneWidget);
    expect(find.text('Indique ta filière'), findsOneWidget);
    expect(find.text('Questions sans réponse'), findsOneWidget);
    expect(find.text('Bibliothèque'), findsOneWidget);
    expect(find.text('0 / 8'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Progression : chiffres clés et mur de badges', (tester) async {
    await _open(tester, AppRoutes.home, height: 5000);
    await tester.tap(find.text('Ma progression'));
    await _settle(tester);

    expect(find.byType(ProgressScreen), findsOneWidget);
    expect(find.text('points de réputation'), findsOneWidget);
    expect(find.text('Niveau 2'), findsOneWidget);
    expect(find.text('Débutant'), findsOneWidget);
    expect(
      find.text('375 XP · encore 375 XP avant le niveau 3'),
      findsOneWidget,
    );
    expect(find.text('2 / 7'), findsOneWidget);
    expect(find.text('86'), findsOneWidget);
    expect(find.text('Labo Signal'), findsOneWidget);
    expect(find.text('2 / 7 expériences · 300 XP gagnés'), findsOneWidget);

    expect(find.text('2 / 8 débloqués'), findsOneWidget);
    expect(find.text('OBTENUS'), findsOneWidget);
    expect(find.text('À DÉBLOQUER'), findsOneWidget);
    expect(find.text('Débloqué le 09/12/2026'), findsOneWidget);
    expect(find.text('Débloqué le 18/11/2026'), findsOneWidget);
    expect(find.text('+150 XP à la clé'), findsOneWidget);
    expect(find.text('Verrouillé'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Progression d’un nouveau compte : aucun badge, c’est dit',
      (tester) async {
    _session = _newcomer;
    MockStore.instance.currentUser = _newcomer;
    await _open(tester, AppRoutes.progress, height: 5000);

    expect(find.text('Niveau 1'), findsOneWidget);
    expect(find.text('0 / 8 débloqué'), findsOneWidget);
    expect(find.textContaining('Aucun badge pour l’instant'), findsOneWidget);
    expect(
      find.textContaining('Tu n’as pas encore commencé d’expérience'),
      findsOneWidget,
    );
    await _close(tester);
  });

  testWidgets('STOODENT+ : vitrine, bouton désactivé, aucun paiement',
      (tester) async {
    await _open(tester, AppRoutes.home);
    await tester.tap(find.text('STOODENT+'));
    await _settle(tester);

    expect(find.byType(PlusScreen), findsOneWidget);
    expect(find.text('Tes questions passent en priorité'), findsOneWidget);
    expect(find.text('Un professeur te répond en premier.'), findsOneWidget);
    expect(find.text('Corrigés détaillés pas à pas'), findsOneWidget);
    expect(find.text('Annales hors ligne'), findsOneWidget);
    expect(find.text('Parcours de révision par épreuve'), findsOneWidget);
    expect(find.text('1\u00A0000\u00A0FCFA'), findsOneWidget);
    expect(find.text('Payé par Mobile Money.'), findsOneWidget);
    expect(
      find.text('Le paiement Mobile Money arrive bientôt.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Bientôt disponible'),
    );
    expect(button.onPressed, isNull);
    await _close(tester);
  });

  testWidgets('Profil : liens vers la progression et STOODENT+',
      (tester) async {
    await _open(tester, '/profile');
    await tester.tap(find.text('Ma progression'));
    await _settle(tester);
    expect(find.byType(ProgressScreen), findsOneWidget);

    await tester.pageBack();
    await _settle(tester);
    await tester.tap(find.text('STOODENT+'));
    await _settle(tester);
    expect(find.byType(PlusScreen), findsOneWidget);
    await _close(tester);
  });
}
