import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/library.dart';
import '../../domain/repositories/library_repository.dart';
import '../datasources/library_remote_datasource.dart';

/// Implémentation du dépôt de la bibliothèque : délègue à la *datasource*
/// et convertit les exceptions en `Failure`.
class LibraryRepositoryImpl implements LibraryRepository {
  LibraryRepositoryImpl(this._remote);

  final LibraryRemoteDataSource _remote;

  @override
  Future<Either<Failure, ProgrammeOverview>> getOverview() {
    return guardRepository(_remote.getOverview);
  }

  @override
  Future<Either<Failure, ProgrammeFiliere>> getFiliere(String code) {
    return guardRepository(() => _remote.getFiliere(code));
  }

  @override
  Future<Either<Failure, ResourcePage>> getResources(
    ResourceQuery query, {
    required int page,
    required int size,
  }) {
    return guardRepository(
      () => _remote.getResources(query, page: page, size: size),
    );
  }

  @override
  Future<Either<Failure, OpenedResource>> openResource(String xId) {
    return guardRepository(() => _remote.openResource(xId));
  }

  @override
  Future<Either<Failure, Unit>> proposeResource(ResourceDraft draft) {
    return guardRepository(() async {
      await _remote.proposeResource(draft);
      return unit;
    });
  }

  @override
  Future<Either<Failure, bool>> reportResource({
    required String xId,
    required ReportReason reason,
    String? details,
  }) {
    return guardRepository(
      () => _remote.reportResource(xId: xId, reason: reason, details: details),
    );
  }
}
