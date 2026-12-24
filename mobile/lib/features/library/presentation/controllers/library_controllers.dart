import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/library.dart';
import '../../domain/usecases/library_usecases.dart';
import '../providers/library_providers.dart';

/// Vue d'ensemble du programme (onglet Bibliothèque).
class ProgrammeOverviewController extends AsyncNotifier<ProgrammeOverview> {
  @override
  Future<ProgrammeOverview> build() => _fetch();

  Future<ProgrammeOverview> _fetch() async {
    final result = await ref
        .read(getProgrammeOverviewUseCaseProvider)
        .call(const NoParams());
    return result.match((failure) => throw failure, (overview) => overview);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }
}

final programmeOverviewControllerProvider =
    AsyncNotifierProvider<ProgrammeOverviewController, ProgrammeOverview>(
  ProgrammeOverviewController.new,
);

/// Programme d'une filière, par code.
class ProgrammeFiliereController
    extends AutoDisposeFamilyAsyncNotifier<ProgrammeFiliere, String> {
  @override
  Future<ProgrammeFiliere> build(String arg) => _fetch();

  Future<ProgrammeFiliere> _fetch() async {
    final result = await ref.read(getProgrammeFiliereUseCaseProvider).call(arg);
    return result.match((failure) => throw failure, (filiere) => filiere);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }
}

final programmeFiliereControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ProgrammeFiliereController, ProgrammeFiliere, String>(
  ProgrammeFiliereController.new,
);

/// État de la liste des documents : les pages déjà chargées, mises bout à bout.
class ResourceListState extends Equatable {
  const ResourceListState({
    required this.items,
    required this.total,
    required this.page,
    required this.totalPages,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Resource> items;
  final int total;
  final int page;
  final int totalPages;
  final bool isLoadingMore;

  /// Message de la dernière page qui n'a pas pu être chargée.
  final String? loadMoreError;

  bool get hasMore => page < totalPages;

  ResourceListState copyWith({
    List<Resource>? items,
    int? total,
    int? page,
    int? totalPages,
    bool? isLoadingMore,
    String? loadMoreError,
  }) {
    return ResourceListState(
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }

  @override
  List<Object?> get props =>
      [items, total, page, totalPages, isLoadingMore, loadMoreError];
}

/// Liste paginée des documents pour un jeu de filtres.
///
/// Provider `family` : chaque combinaison de filtres a sa propre liste.
class ResourcesController
    extends AutoDisposeFamilyAsyncNotifier<ResourceListState, ResourceQuery> {
  static const int pageSize = AppConstants.defaultPageSize;

  @override
  Future<ResourceListState> build(ResourceQuery arg) => _first();

  Future<ResourcePage> _page(int page) async {
    final result = await ref.read(getResourcesUseCaseProvider).call(
          GetResourcesParams(query: arg, page: page, size: pageSize),
        );
    return result.match((failure) => throw failure, (p) => p);
  }

  Future<ResourceListState> _first() async {
    final first = await _page(1);
    return ResourceListState(
      items: first.items,
      total: first.total,
      page: first.page < 1 ? 1 : first.page,
      totalPages: first.totalPages,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_first);
  }

  /// Charge la page suivante et l'ajoute à la liste.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _page(current.page + 1);
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...next.items],
          total: next.total,
          page: next.page,
          totalPages: next.totalPages,
          isLoadingMore: false,
        ),
      );
    } on Failure catch (failure) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: failure.message),
      );
    }
  }

  /// « Ouvrir » : compte l'ouverture, met le compteur à jour dans la liste,
  /// et renvoie l'adresse à ouvrir dans le navigateur.
  Future<Either<Failure, OpenedResource>> open(Resource resource) async {
    final result = await ref.read(openResourceUseCaseProvider).call(resource.xId);
    result.match((_) {}, (opened) {
      final current = state.valueOrNull;
      if (current == null) return;
      state = AsyncData(
        current.copyWith(
          items: [
            for (final item in current.items)
              item.xId == resource.xId
                  ? item.copyWith(openCount: opened.openCount)
                  : item,
          ],
        ),
      );
    });
    return result;
  }

  Future<Either<Failure, bool>> report(
    Resource resource,
    ReportReason reason,
    String? details,
  ) async {
    final result = await ref.read(reportResourceUseCaseProvider).call(
          ReportResourceParams(
            xId: resource.xId,
            reason: reason,
            details: details,
          ),
        );
    // Une fiche masquée par le signalement disparaît de la liste.
    if (result.getOrElse((_) => false)) await refresh();
    return result;
  }
}

final resourcesControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ResourcesController, ResourceListState, ResourceQuery>(
  ResourcesController.new,
);
