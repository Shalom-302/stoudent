import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/library.dart';
import '../repositories/library_repository.dart';

/// Use Case : la vue d'ensemble du programme (33 filières).
class GetProgrammeOverviewUseCase implements UseCase<ProgrammeOverview, NoParams> {
  const GetProgrammeOverviewUseCase(this._repository);

  final LibraryRepository _repository;

  @override
  Future<Either<Failure, ProgrammeOverview>> call(NoParams params) {
    return _repository.getOverview();
  }
}

/// Use Case : les épreuves d'une filière (paramètre : son code).
class GetProgrammeFiliereUseCase implements UseCase<ProgrammeFiliere, String> {
  const GetProgrammeFiliereUseCase(this._repository);

  final LibraryRepository _repository;

  @override
  Future<Either<Failure, ProgrammeFiliere>> call(String params) {
    return _repository.getFiliere(params);
  }
}

/// Use Case : une page de documents.
class GetResourcesUseCase implements UseCase<ResourcePage, GetResourcesParams> {
  const GetResourcesUseCase(this._repository);

  final LibraryRepository _repository;

  @override
  Future<Either<Failure, ResourcePage>> call(GetResourcesParams params) {
    return _repository.getResources(
      params.query,
      page: params.page,
      size: params.size,
    );
  }
}

class GetResourcesParams extends Equatable {
  const GetResourcesParams({
    required this.query,
    this.page = 1,
    this.size = 20,
  });

  final ResourceQuery query;
  final int page;
  final int size;

  @override
  List<Object?> get props => [query, page, size];
}

/// Use Case : ouvrir un document (paramètre : son `x_id`).
class OpenResourceUseCase implements UseCase<OpenedResource, String> {
  const OpenResourceUseCase(this._repository);

  final LibraryRepository _repository;

  @override
  Future<Either<Failure, OpenedResource>> call(String params) {
    return _repository.openResource(params);
  }
}

/// Use Case : proposer un document.
///
/// Règle portée par le domaine : les bornes du serveur sont vérifiées avant
/// l'envoi ([ResourceDraft.validate]).
class ProposeResourceUseCase implements UseCase<Unit, ResourceDraft> {
  const ProposeResourceUseCase(this._repository);

  final LibraryRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(ResourceDraft params) async {
    final error = params.validate();
    if (error != null) return Left(ValidationFailure(error));
    return _repository.proposeResource(params);
  }
}

/// Use Case : signaler une fiche.
class ReportResourceUseCase implements UseCase<bool, ReportResourceParams> {
  const ReportResourceUseCase(this._repository);

  final LibraryRepository _repository;

  static const int detailsMax = 500;

  @override
  Future<Either<Failure, bool>> call(ReportResourceParams params) async {
    final details = params.details?.trim() ?? '';
    if (details.length > detailsMax) {
      return const Left(
        ValidationFailure('La précision fait au plus $detailsMax caractères.'),
      );
    }
    return _repository.reportResource(
      xId: params.xId,
      reason: params.reason,
      details: details.isEmpty ? null : details,
    );
  }
}

class ReportResourceParams extends Equatable {
  const ReportResourceParams({
    required this.xId,
    required this.reason,
    this.details,
  });

  final String xId;
  final ReportReason reason;
  final String? details;

  @override
  List<Object?> get props => [xId, reason, details];
}
