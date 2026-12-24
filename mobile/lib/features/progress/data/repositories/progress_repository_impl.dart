import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/progress.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_remote_datasource.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this._remote);

  final ProgressRemoteDataSource _remote;

  @override
  Future<Either<Failure, Progress>> getProgress() =>
      guardRepository(_remote.getProgress);

  @override
  Future<Either<Failure, List<Achievement>>> getAchievements() =>
      guardRepository(_remote.getAchievements);
}
