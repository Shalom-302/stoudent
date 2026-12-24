import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stoudent/core/routing/app_routes.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stoudent/features/auth/presentation/controllers/auth_state.dart';
import 'package:stoudent/features/community/presentation/screens/ask_question_screen.dart';
import 'package:stoudent/features/community/presentation/screens/edit_question_screen.dart';
import 'package:stoudent/features/community/presentation/screens/question_detail_screen.dart';
import 'package:stoudent/features/community/presentation/screens/questions_feed_screen.dart';
import 'package:stoudent/shared/mock/mock_community.dart';
import 'package:stoudent/shared/mock/mock_store.dart';

/// Parcours hors ligne (mode démonstration) des écrans de la communauté,
/// avec Awa (RIT, BTS 2) connectée.

const _awa = AuthUser(
  id: 1,
  xId: 'demo0000awa1',
  phone: '2250700000001',
  pseudo: MockCommunity.studentPseudo,
  filiere: 'RIT',
  level: 'BTS 2',
);

class _FakeAuth extends AuthController {
  @override
  AuthState build() =>
      const AuthState(status: AuthStatus.authenticated, user: _awa);
}

GoRouter _router(String initial) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const QuestionsFeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.askQuestion,
        builder: (_, state) => AskQuestionScreen(
          title: state.uri.queryParameters['title'],
          filiere: state.uri.queryParameters['filiere'],
          subject: state.uri.queryParameters['subject'],
        ),
      ),
      GoRoute(
        path: AppRoutes.questionDetail,
        builder: (_, state) =>
            QuestionDetailScreen(xId: state.pathParameters['xId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.editQuestion,
        builder: (_, state) =>
            EditQuestionScreen(xId: state.pathParameters['xId'] ?? ''),
      ),
    ],
  );
}

late ProviderContainer _container;

/// [height] : assez haut pour construire toute la liste ; plus bas pour les
/// parcours qui changent de page (la transition en fait une image).
Future<void> _open(
  WidgetTester tester,
  String location, {
  double height = 5000,
  double width = 480,
}) async {
  await tester.binding.setSurfaceSize(Size(width, height));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  _container = ProviderContainer(
    overrides: [authControllerProvider.overrideWith(_FakeAuth.new)],
  );
  addTearDown(_container.dispose);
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

MockQuestion _question(String inTitle) => MockStore.instance.community.questions
    .firstWhere((q) => q.title.contains(inTitle));

void main() {
  setUp(() {
    MockStore.instance
      ..community = MockCommunity()
      ..currentUser = _awa;
  });

  testWidgets('Fil : cartes, « qui a aimé », meilleure réponse, tri et tag',
      (tester) async {
    await _open(tester, AppRoutes.home, height: 9000);

    expect(find.text('Toutes les questions'), findsOneWidget);
    expect(find.text('9 questions'), findsOneWidget);
    expect(find.text('Ma filière · RIT'), findsOneWidget);
    expect(find.text('Poser une question'), findsOneWidget);
    expect(
      find.text('Toi, Oumar, Patrick et 11 autres trouvent ça utile'),
      findsOneWidget,
    );
    expect(find.text('Meilleure réponse'), findsWidgets);
    expect(find.text('Validée prof'), findsWidgets);
    expect(find.text('Pas encore de réponse.'), findsNWidgets(2));
    // Une question d'un autre sans réponse invite à aider ; la sienne non.
    expect(find.text('Sois le premier à aider'), findsOneWidget);

    // Tri « Sans réponse ».
    await tester.ensureVisible(find.text('Sans réponse'));
    await tester.pump();
    await tester.tap(find.text('Sans réponse'));
    await _settle(tester);
    expect(find.text('2 questions'), findsOneWidget);

    await tester.ensureVisible(find.text('Récentes'));
    await tester.pump();
    await tester.tap(find.text('Récentes'));
    await _settle(tester);

    // Toucher un tag filtre le fil ; « Effacer les filtres » le rétablit.
    await tester.tap(find.text('#merise'));
    await _settle(tester);
    expect(find.text('1 question · tag #merise'), findsOneWidget);
    await tester.tap(find.text('Effacer les filtres'));
    await _settle(tester);
    expect(find.text('9 questions'), findsOneWidget);

    // Filtre « Ma filière ».
    await tester.tap(find.text('Ma filière · RIT'));
    await _settle(tester);
    expect(
      find.text('Questions · RIT · Réseaux informatiques et télécommunications'),
      findsOneWidget,
    );
    expect(find.text('3 questions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Fil : 👍 sans quitter le fil, puis commentaire', (tester) async {
    await _open(tester, AppRoutes.home, height: 9000);
    final java = _question('Java');
    expect(java.votes.containsKey('Awa'), isFalse);

    final card = find.ancestor(
      of: find.text(java.title),
      matching: find.byWidgetPredicate((w) => w.key == ValueKey(java.xId)),
    );
    await tester.tap(
      find.descendant(of: card, matching: find.text('Utile')).first,
    );
    await _settle(tester);
    expect(java.votes['Awa'], 1);
    expect(
      find.descendant(
        of: card,
        matching: find.text('Toi, Eric et Yao trouvent ça utile'),
      ),
      findsOneWidget,
    );

    // Réappuyer retire le vote.
    await tester.tap(
      find.descendant(of: card, matching: find.text('Utile')).first,
    );
    await _settle(tester);
    expect(java.votes.containsKey('Awa'), isFalse);

    await tester.tap(
      find.descendant(of: card, matching: find.text('Commenter')).first,
    );
    await _settle(tester);
    expect(find.text('Aucun commentaire pour l’instant.'), findsOneWidget);
    await tester.enterText(
      find.descendant(of: card, matching: find.byType(TextField)),
      'Regarde la trace complète.',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Envoyer le commentaire'));
    await _settle(tester);
    expect(java.comments.single.body, 'Regarde la trace complète.');
    expect(find.text('Regarde la trace complète.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Question : réponses, badges, merci, répondre', (tester) async {
    final shannon = _question('Shannon');
    await _open(tester, AppRoutes.questionDetailOf(shannon.xId));

    expect(find.text(shannon.title), findsOneWidget);
    expect(find.text('2 réponses'), findsOneWidget);
    expect(find.text('Validée par un professeur'), findsOneWidget);
    expect(find.text('Partager sur WhatsApp'), findsOneWidget);
    // La question n'est pas la sienne : signaler, pas modifier.
    expect(find.text('Signaler'), findsNWidgets(2));
    // Sa propre réponse : modifier, supprimer.
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
    // Awa n'est pas l'auteur de la question ni professeur.
    expect(find.text('Choisir comme meilleure réponse'), findsNothing);
    expect(find.text('Valider (prof)'), findsNothing);

    final ibrahim = shannon.answers.firstWhere((a) => a.author == 'Ibrahim');
    expect(ibrahim.thanks.contains('Awa'), isFalse);
    await tester.tap(find.text('Merci').first);
    await _settle(tester);
    expect(ibrahim.thanks.contains('Awa'), isTrue);

    await tester.enterText(
      find.widgetWithText(TextField, 'Ton explication…'),
      'Pense aussi au filtre anti-repliement avant l’échantillonneur.',
    );
    await tester.tap(find.text('Publier ma réponse'));
    await _settle(tester);
    expect(shannon.answers, hasLength(3));
    expect(find.text('3 réponses'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sa question : choisir la meilleure réponse, modifier',
      (tester) async {
    final mine = _question('switch de niveau 2');
    await _open(tester, AppRoutes.questionDetailOf(mine.xId));

    expect(find.text('Choisir comme meilleure réponse'), findsNWidgets(2));
    // Une question qui a des réponses ne se supprime plus.
    expect(find.text('Supprimer'), findsNothing);
    await tester.tap(find.text('Choisir comme meilleure réponse').first);
    await _settle(tester);
    expect(mine.answers.where((a) => a.isAccepted), hasLength(1));
    expect(find.text('Meilleure réponse'), findsNWidgets(2));

    await tester.tap(find.text('Modifier'));
    await _settle(tester);
    expect(find.text('Modifier la question'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, mine.title),
      'Quelle différence entre un switch et un routeur ?',
    );
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(mine.title, 'Quelle différence entre un switch et un routeur ?');
    expect(mine.edited, isTrue);
    expect(find.textContaining('· modifiée'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Poser une question : préremplie, doublons proposés, publiée',
      (tester) async {
    await _open(
      tester,
      AppRoutes.askQuestionWith(filiere: 'IDA', subject: 'Bases de données'),
    );

    expect(find.widgetWithText(TextFormField, 'IDA'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.widgetWithText(TextField, 'Matière (facultatif)'),
          )
          .controller
          ?.text,
      'Bases de données',
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Association n,n dans un MCD');
    await _settle(tester);
    expect(find.text('Ces questions ressemblent à la tienne :'), findsOneWidget);
    expect(
      find.textContaining(
        'Comment passer du MCD au MLD avec une association n,n ?   3 réponses',
        findRichText: true,
      ),
      findsOneWidget,
    );

    // Détail trop court : refusé avant tout envoi.
    await tester.tap(find.text('Publier la question'));
    await _settle(tester);
    expect(MockStore.instance.community.questions, hasLength(9));

    await tester.enterText(
      fields.at(1),
      'Je ne sais pas où placer la propriété portée par l’association.',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Tags'), 'merise, #MCD');
    await tester.tap(find.text('Publier la question'));
    await _settle(tester);

    final created = MockStore.instance.community.questions.last;
    expect(created.title, 'Association n,n dans un MCD');
    expect(created.filiere, 'IDA');
    expect(created.subject, 'Bases de données');
    expect(created.tags, ['merise', 'mcd']);
    expect(created.author, 'Awa');
    // Le formulaire a laissé sa place à la question publiée.
    expect(find.text('0 réponse'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Petit écran (320 px, texte agrandi) : aucun débordement',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _open(tester, AppRoutes.home, height: 14000, width: 320);
    expect(find.text('9 questions'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());

    for (final title in ['Shannon', 'switch de niveau 2', 'Amortissement']) {
      await _open(
        tester,
        AppRoutes.questionDetailOf(_question(title).xId),
        width: 320,
        height: 8000,
      );
      expect(find.text('Ta réponse'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }

    await _open(tester, AppRoutes.askQuestion, width: 320);
    expect(find.text('Publier la question'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
