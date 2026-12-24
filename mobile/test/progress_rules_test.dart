import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:stoudent/core/constants/api_endpoints.dart';
import 'package:stoudent/core/error/failures.dart';
import 'package:stoudent/core/routing/app_routes.dart';
import 'package:stoudent/core/usecase/usecase.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/community/domain/entities/author.dart';
import 'package:stoudent/features/community/domain/entities/question.dart';
import 'package:stoudent/features/home/presentation/providers/home_providers.dart';
import 'package:stoudent/features/plus/domain/entities/plus_offer.dart';
import 'package:stoudent/features/progress/data/datasources/progress_mock_datasource.dart';
import 'package:stoudent/features/progress/data/models/progress_models.dart';
import 'package:stoudent/features/progress/domain/entities/progress.dart';
import 'package:stoudent/features/progress/domain/repositories/progress_repository.dart';
import 'package:stoudent/features/progress/domain/usecases/progress_usecases.dart';
import 'package:stoudent/shared/mock/mock_progress.dart';
import 'package:stoudent/shared/mock/mock_store.dart';

class _Repo implements ProgressRepository {
  _Repo({this.progressFails = false});

  final bool progressFails;

  @override
  Future<Either<Failure, Progress>> getProgress() async => progressFails
      ? const Left(NetworkFailure())
      : const Right(Progress(achievementsUnlocked: 1));

  @override
  Future<Either<Failure, List<Achievement>>> getAchievements() async =>
      const Right([
        Achievement(xId: 'a', name: 'A', slug: 'a'),
        Achievement(xId: 'b', name: 'B', slug: 'b', unlocked: true),
      ]);
}

Question _question(String xId, int answers) => Question(
      xId: xId,
      title: 'Titre $xId',
      excerpt: '',
      filiere: 'RIT',
      author: const Author(pseudo: 'Awa'),
      createdAt: DateTime(2026, 12, 1),
      answerCount: answers,
    );

void main() {
  test('Chemins de l’API réelle', () {
    expect(ApiEndpoints.studentProgress, '/students/me/progress');
    expect(ApiEndpoints.studentAchievements, '/students/me/achievements');
  });

  test('Progression : lecture de la réponse du serveur', () {
    final progress = ProgressModel.fromJson({
      'level': {
        'level_number': 2,
        'total_xp': 375,
        'xp_into_level': 125,
        'xp_for_next_level': 375,
        'progress_percent': 25,
        'title': 'Débutant',
      },
      'total_experiments': 7,
      'completed_experiments': 2,
      'in_progress_experiments': 1,
      'average_score': 86,
      'achievements_unlocked': 2,
      'labs': [
        {
          'lab_slug': 'signal-lab',
          'lab_name': 'Labo Signal',
          'total_experiments': 7,
          'completed_experiments': 2,
          'progress_percent': 29,
          'xp_earned': 300,
        },
      ],
    });
    expect(progress.level.levelNumber, 2);
    expect(progress.level.title, 'Débutant');
    expect(progress.level.fraction, 0.25);
    expect(progress.completedExperiments, 2);
    expect(progress.averageScore, 86);
    expect(progress.labs.single.labName, 'Labo Signal');
    expect(progress.labs.single.xpEarned, 300);
    expect(progress.labUntouched, isFalse);

    // Réponse vide ou inattendue : des zéros, pas d'exception.
    final empty = ProgressModel.fromJson(null);
    expect(empty.level.levelNumber, 1);
    expect(empty.labs, isEmpty);
    expect(empty.labUntouched, isTrue);
  });

  test('Badges : lecture, date et description facultatives', () {
    final list = ProgressModel.achievementsFromJson([
      {
        'x_id': 'abc12345',
        'name': 'Premiers pas',
        'slug': 'premiers-pas',
        'description': 'Valider une première expérience.',
        'icon': 'footprints',
        'xp_reward': 25,
        'unlocked': true,
        'unlocked_at': '2026-11-18T17:40:00Z',
      },
      {
        'x_id': 'abc12346',
        'name': '1000 XP',
        'slug': 'mille-xp',
        'description': null,
        'icon': 'zap',
        'xp_reward': 0,
        'unlocked': false,
        'unlocked_at': null,
      },
    ]);
    expect(list.first.unlocked, isTrue);
    expect(list.first.unlockedAt, isNotNull);
    expect(list.last.description, isNull);
    expect(list.last.unlockedAt, isNull);
    expect(ProgressModel.achievementsFromJson({'oops': 1}), isEmpty);
  });

  test('Mur de badges : obtenus d’abord, le plus récent en tête', () {
    final wall = BadgeWall.of([
      const Achievement(xId: '1', name: 'Verrouillé 1', slug: 'l1'),
      Achievement(
        xId: '2',
        name: 'Ancien',
        slug: 'old',
        unlocked: true,
        unlockedAt: DateTime(2026, 11, 1),
      ),
      const Achievement(xId: '3', name: 'Verrouillé 2', slug: 'l2'),
      Achievement(
        xId: '4',
        name: 'Récent',
        slug: 'new',
        unlocked: true,
        unlockedAt: DateTime(2026, 12, 1),
      ),
    ]);
    expect(wall.unlocked.map((a) => a.slug), ['new', 'old']);
    expect(wall.locked.map((a) => a.slug), ['l1', 'l2']);
    expect(wall.total, 4);
    expect(wall.summary, '2 / 4 débloqués');
    expect(
      BadgeWall.of(const [Achievement(xId: '1', name: 'A', slug: 'a')]).summary,
      '0 / 1 débloqué',
    );
    expect(BadgeWall.of(const []).isEmpty, isTrue);
  });

  test('Vue d’ensemble : les deux réponses réunies, un échec l’emporte',
      () async {
    final ok = await GetProgressOverviewUseCase(_Repo())(const NoParams());
    final overview = ok.getOrElse((_) => throw StateError('échec'));
    expect(overview.progress.achievementsUnlocked, 1);
    expect(overview.badges.unlocked.single.slug, 'b');
    expect(overview.badges.locked.single.slug, 'a');

    final ko = await GetProgressOverviewUseCase(_Repo(progressFails: true))(
      const NoParams(),
    );
    expect(ko.isLeft(), isTrue);
    expect(ko.getLeft().toNullable(), isA<NetworkFailure>());
  });

  test('Jeu de démonstration : même échelle d’XP que le serveur', () {
    final zero = MockProgress.levelFor(0);
    expect(zero.levelNumber, 1);
    expect(zero.xpForNextLevel, 250);
    expect(zero.title, 'Débutant');

    final awa = MockProgress.levelFor(375);
    expect(awa.levelNumber, 2);
    expect(awa.xpIntoLevel, 125);
    expect(awa.xpForNextLevel, 375);
    expect(awa.progressPercent, 25);

    // Niveau 3 à 750 XP cumulés (250 + 500) : « Apprenti ».
    expect(MockProgress.levelFor(750).levelNumber, 3);
    expect(MockProgress.levelFor(750).title, 'Apprenti');
    expect(MockProgress.levelFor(749).levelNumber, 2);
  });

  test('Source simulée : Awa a deux badges, un nouveau compte aucun',
      () async {
    final store = MockStore.instance..progress = MockProgress();
    store.currentUser = const AuthUser(id: 1, phone: '2250700000001');
    final source = ProgressMockDataSource();
    final progress = await source.getProgress();
    final badges = BadgeWall.of(await source.getAchievements());
    expect(badges.total, 8);
    expect(badges.unlocked.map((a) => a.slug),
        ['fourier-explorer', 'premiers-pas']);
    // Les deux réponses disent la même chose.
    expect(progress.achievementsUnlocked, badges.unlocked.length);
    expect(progress.level.totalXp, 375);

    store.currentUser = const AuthUser(id: 77, phone: '2250700000077');
    final fresh = await source.getProgress();
    expect(fresh.labUntouched, isTrue);
    expect(
      BadgeWall.of(await source.getAchievements()).unlocked,
      isEmpty,
    );
  });

  test('Accueil : trois questions sans réponse au plus', () {
    final kept = unansweredOnly([
      _question('a', 0),
      _question('b', 2),
      _question('c', 0),
      _question('d', 0),
      _question('e', 0),
    ]);
    expect(kept.map((q) => q.xId), ['a', 'c', 'd']);
  });

  test('Accueil : raccourci vers la bibliothèque de sa filière', () {
    expect(libraryCodeOf('RIT'), 'RIT');
    expect(libraryCodeOf('rit'), 'RIT');
    // Ancien code converti.
    expect(libraryCodeOf('FC'), 'FCGE');
    // Filière hors BTS ou absente : pas de page dédiée.
    expect(libraryCodeOf('Licence de droit'), isNull);
    expect(libraryCodeOf(null), isNull);
  });

  test('« Photographier mon exercice » : paramètre de route camera=1', () {
    expect(AppRoutes.askQuestionWith(camera: true), '/questions/ask?camera=1');
    expect(AppRoutes.askQuestionWith(), '/questions/ask');
  });

  test('STOODENT+ : 1 000 FCFA par mois, paiement pas encore ouvert', () {
    expect(PlusOffer.monthlyPriceFcfa, 1000);
    expect(PlusOffer.paymentAvailable, isFalse);
    expect(PlusOffer.benefits, hasLength(4));
    expect(PlusOffer.benefits.first.title, 'Tes questions passent en priorité');
  });
}
