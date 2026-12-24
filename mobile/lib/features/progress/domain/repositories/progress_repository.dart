import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/progress.dart';

abstract interface class ProgressRepository {
  Future<Either<Failure, Progress>> getProgress();

  Future<Either<Failure, List<Achievement>>> getAchievements();
}
