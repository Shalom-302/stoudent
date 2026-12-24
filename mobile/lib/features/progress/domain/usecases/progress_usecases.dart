import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/progress.dart';
import '../repositories/progress_repository.dart';

/// Use Case : lire ma progression globale.
class GetProgressUseCase implements UseCase<Progress, NoParams> {
  const GetProgressUseCase(this._repository);

  final ProgressRepository _repository;

  @override
  Future<Either<Failure, Progress>> call(NoParams params) =>
      _repository.getProgress();
}

/// Use Case : lire le mur de badges (tout le catalogue).
class GetAchievementsUseCase implements UseCase<List<Achievement>, NoParams> {
  const GetAchievementsUseCase(this._repository);

  final ProgressRepository _repository;

  @override
  Future<Either<Failure, List<Achievement>>> call(NoParams params) =>
      _repository.getAchievements();
}

/// Use Case : progression et badges ensemble, pour l'écran Progression. Les
/// deux appels partent en même temps ; le premier échec l'emporte.
class GetProgressOverviewUseCase
    implements UseCase<ProgressOverview, NoParams> {
  const GetProgressOverviewUseCase(this._repository);

  final ProgressRepository _repository;

  @override
  Future<Either<Failure, ProgressOverview>> call(NoParams params) async {
    final progressCall = _repository.getProgress();
    final achievementsCall = _repository.getAchievements();
    final progress = await progressCall;
    final achievements = await achievementsCall;
    return progress.flatMap(
      (p) => achievements.map(
        (list) => ProgressOverview(progress: p, badges: BadgeWall.of(list)),
      ),
    );
  }
}
