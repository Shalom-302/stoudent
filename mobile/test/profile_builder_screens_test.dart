import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stoudent/core/routing/app_routes.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_state.dart';
import 'package:stoudent/features/library/presentation/screens/documents_screen.dart';
import 'package:stoudent/features/library/presentation/screens/filiere_screen.dart';
import 'package:stoudent/features/library/presentation/screens/library_screen.dart';
import 'package:stoudent/features/library/presentation/screens/propose_resource_screen.dart';
import 'package:stoudent/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:stoudent/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:stoudent/features/profile/presentation/screens/account_screen.dart';
import 'package:stoudent/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:stoudent/features/profile/presentation/screens/profile_screen.dart';
import 'package:stoudent/shared/mock/mock_community.dart';
import 'package:stoudent/shared/mock/mock_library.dart';
import 'package:stoudent/shared/mock/mock_profile.dart';
import 'package:stoudent/shared/mock/mock_store.dart';

/// Parcours hors ligne (mode démonstration) des écrans Bibliothèque,
/// Notifications et Profil, avec Awa (RIT, BTS 2) connectée.

const _awa = AuthUser(
  id: MockProfile.awaId,
  xId: 'demo0000awa1',
  phone: '2250700000001',
  pseudo: 'Awa',
  filiere: 'RIT',
  level: 'BTS 2',
);

/// Session déjà ouverte, sans stockage ni réseau. `refreshUser` relit le
/// membre simulé, comme le ferait `/auth/me`.
class _FakeAuth extends AuthController {
  int tokenReplaced = 0;

  @override
  AuthState build() =>
      const AuthState(status: AuthStatus.authenticated, user: _awa);

  @override
  Future<void> refreshUser() async {
    final user = MockStore.instance.currentUser;
    if (user != null) state = state.copyWith(user: user);
  }

  @override
  Future<void> replaceAccessToken(String token) async => tokenReplaced++;

  @override
  Future<void> logout() async {
    MockStore.instance.currentUser = null;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

GoRouter _router(String initial) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/library', builder: (_, __) => const LibraryScreen()),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, __) => const Scaffold(body: Text('Bienvenue')),
      ),
      GoRoute(
        path: AppRoutes.askQuestion,
        builder: (_, state) => Scaffold(
          body: Text('Poser : ${state.uri.queryParameters['title']} / '
              '${state.uri.queryParameters['filiere']} / '
              '${state.uri.queryParameters['subject']}'),
        ),
      ),
      GoRoute(
        path: AppRoutes.questionDetail,
        builder: (_, state) =>
            Scaffold(body: Text('Question ${state.pathParameters['xId']}')),
      ),
      GoRoute(
        path: AppRoutes.proposeResource,
        builder: (_, state) => ProposeResourceScreen(
          initialFiliere: state.uri.queryParameters['filiere'],
          initialSubject: state.uri.queryParameters['subject'],
        ),
      ),
      GoRoute(
        path: AppRoutes.libraryFiliere,
        builder: (_, state) =>
            FiliereScreen(code: state.pathParameters['code'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.libraryDocuments,
        builder: (_, state) => DocumentsScreen(
          code: state.pathParameters['code'] ?? '',
          epreuve: state.uri.queryParameters['epreuve'],
          other: state.uri.queryParameters['other'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (_, __) => const EditProfileScreen(),
      ),
      GoRoute(path: AppRoutes.account, builder: (_, __) => const AccountScreen()),
    ],
  );
}

late ProviderContainer _container;

Future<void> _open(WidgetTester tester, String location) async {
  // Écran haut : les listes construisent (presque) toutes leurs lignes.
  await tester.binding.setSurfaceSize(const Size(480, 5000));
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
  for (var i = 0; i < 8; i++) {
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
    final store = MockStore.instance;
    store.community = MockCommunity();
    store.library = MockLibrary();
    store.profile = MockProfile(store.community);
    store.currentUser = _awa;
  });

  testWidgets('Bibliothèque : ma filière, ses épreuves, ses documents',
      (tester) async {
    await _open(tester, '/library');

    // La filière du membre en tête, avec sa couverture.
    expect(find.text('TA FILIÈRE'), findsOneWidget);
    expect(
      find.text('RIT · Réseaux informatiques et télécommunications'),
      findsOneWidget,
    );
    expect(
      find.textContaining('4/5 épreuves avec des documents · 14 documents'),
      findsOneWidget,
    );
    expect(find.text('Filières industrielles'), findsOneWidget);
    expect(find.text('Filières tertiaires'), findsOneWidget);

    // Bas de la liste : proposer un document, droits d'auteur.
    await tester.drag(find.byType(ListView), const Offset(0, -8000));
    await _settle(tester);
    expect(find.text('Droits d’auteur'), findsOneWidget);
    expect(find.text('Proposer un document'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 8000));
    await _settle(tester);

    // Filière : épreuves officielles, coefficient, épreuve vide.
    await tester.tap(find.text('TA FILIÈRE'));
    await _settle(tester);
    expect(find.text('Réseaux informatiques'), findsOneWidget);
    expect(find.text('coef 4'), findsNWidgets(2));
    expect(find.textContaining('Épreuve orale'), findsOneWidget);
    expect(
      find.text('Pas encore de document. Tu en connais un ? Propose-le.'),
      findsOneWidget,
    );
    expect(find.text('Autres documents de la filière'), findsOneWidget);

    // Documents d'une épreuve, puis filtre par type.
    await tester.tap(find.text('Réseaux informatiques'));
    await _settle(tester);
    expect(find.text('5 documents'), findsOneWidget);
    expect(find.text('Poser une question'), findsNWidgets(5));
    expect(find.textContaining('Hébergé par fomesoutra.com'), findsNWidgets(5));

    await tester.tap(find.text('Corrigés'));
    await _settle(tester);
    expect(find.text('1 document'), findsOneWidget);
    expect(
      find.text('Corrigé de réseaux informatiques, session 2025'),
      findsOneWidget,
    );

    // « Poser une question » part vers le formulaire prérempli.
    await tester.tap(find.text('Poser une question'));
    await _settle(tester);
    expect(
      find.text('Poser : Corrigé de réseaux informatiques, session 2025 / '
          'RIT / Réseaux informatiques'),
      findsOneWidget,
    );

    await _close(tester);
  });

  testWidgets('Proposer un document : visible après validation',
      (tester) async {
    await _open(tester, '${AppRoutes.proposeResource}?filiere=RIT');

    await tester.tap(find.text('Proposer'));
    await _settle(tester);
    expect(find.text('Au moins 5 caractères.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'Sujet de télécoms 2023',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Lien'),
      'https://www.fomesoutra.com/bts/rit/telecoms-2023',
    );
    await tester.tap(find.text('Proposer'));
    await _settle(tester);

    expect(find.text('Merci !'), findsOneWidget);
    expect(find.textContaining('visible après validation'), findsOneWidget);
    expect(MockStore.instance.library.pending, hasLength(1));
    expect(MockStore.instance.library.pending.single.filiere, 'RIT');

    await _close(tester);
  });

  testWidgets('Notifications : pastille, lecture à l’ouverture, lien',
      (tester) async {
    await _open(tester, '/notifications');

    expect(_container.read(unreadNotificationsCountProvider), 2);
    expect(find.textContaining('«'), findsNWidgets(6));
    expect(
      find.text('Aïcha a choisi ta réponse comme la meilleure'),
      findsOneWidget,
    );

    // Ce que fait la barre d'onglets quand l'onglet est choisi.
    // (Non attendu : les délais simulés n'avancent qu'avec `pump`.)
    _container.read(notificationsControllerProvider.notifier).openTab();
    await _settle(tester);
    expect(_container.read(unreadNotificationsCountProvider), 0);
    expect(
      MockStore.instance.profile.notificationsOf(_awa).every((n) => n.isRead),
      isTrue,
    );

    // Toucher une ligne ouvre la question.
    await tester.tap(find.text('Oumar a répondu à ta question'));
    await _settle(tester);
    expect(find.textContaining('Question demo'), findsOneWidget);

    await _close(tester);
  });

  testWidgets('Profil : identité, liens, modification', (tester) async {
    await _open(tester, '/profile');

    expect(find.text('Awa'), findsOneWidget);
    expect(find.text('85'), findsOneWidget);
    expect(find.text('Étudiant'), findsOneWidget);
    expect(find.text('BTS 2'), findsOneWidget);
    for (final link in [
      'Modifier mon profil',
      'Compte',
      'Labo virtuel',
      'Règles',
      'Confidentialité',
      'Se déconnecter',
    ]) {
      expect(find.text(link), findsOneWidget);
    }

    // Changer de filière : le labo (RIT seulement) disparaît du profil.
    await tester.tap(find.text('Modifier mon profil'));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Filière'), 'IDA');
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    expect(MockStore.instance.currentUser?.filiere, 'IDA');
    expect(_container.read(authControllerProvider).user?.filiere, 'IDA');
    expect(
      find.text('IDA · Informatique développeur d’applications'),
      findsOneWidget,
    );
    expect(find.text('Labo virtuel'), findsNothing);

    await _close(tester);
  });

  testWidgets('Compte : mot de passe, numéro en deux étapes, suppression',
      (tester) async {
    await _open(tester, AppRoutes.account);
    final auth =
        _container.read(authControllerProvider.notifier) as _FakeAuth;

    // Mot de passe : la règle est vérifiée avant l'envoi.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Actuel'),
      MockProfile.demoPassword,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nouveau'),
      'abcdefghij',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmer'),
      'abcdefghij',
    );
    await tester.tap(find.text('Changer le mot de passe'));
    await _settle(tester);
    expect(find.textContaining('Mélange au moins deux types'), findsOneWidget);
    expect(auth.tokenReplaced, 0);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nouveau'),
      'Nouveau-2027',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmer'),
      'Nouveau-2027',
    );
    await tester.tap(find.text('Changer le mot de passe'));
    await _settle(tester);
    expect(auth.tokenReplaced, 1);
    expect(
      MockStore.instance.profile.checkPassword(_awa, 'Nouveau-2027'),
      isTrue,
    );

    // Numéro : mot de passe + nouveau numéro, puis code.
    await tester.enterText(
      find.widgetWithText(TextField, 'Nouveau numéro'),
      '07 88 01 62 04',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mot de passe actuel'),
      'Nouveau-2027',
    );
    await tester.pump();
    await tester.tap(find.text('Recevoir un code'));
    await _settle(tester);
    expect(
      find.text('Code reçu sur WhatsApp au +225 07 88 01 62 04'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, MockProfile.demoCode);
    await tester.pump();
    await tester.tap(find.text('Confirmer le numéro'));
    await _settle(tester);
    expect(MockStore.instance.currentUser?.phone, '2250788016204');
    expect(
      find.textContaining('Numéro actuel : +225 07 88 01 62 04'),
      findsOneWidget,
    );

    // Suppression : mot de passe et confirmation explicite.
    await tester.tap(find.text('Supprimer mon compte…'));
    await tester.pump();
    final delete = find.widgetWithText(FilledButton, 'Supprimer définitivement');
    expect(tester.widget<FilledButton>(delete).onPressed, isNull);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mot de passe'),
      'Nouveau-2027',
    );
    await tester.tap(find.text('Je comprends que c’est définitif.'));
    await tester.pump();
    expect(tester.widget<FilledButton>(delete).onPressed, isNotNull);
    await tester.tap(delete);
    await _settle(tester);
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(
      _container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );

    await _close(tester);
  });
}
