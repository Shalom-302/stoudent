import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../providers/community_providers.dart';

/// Filtres du fil : filière, matière, tag, recherche et tri.
class FeedFilters extends Equatable {
  const FeedFilters({
    this.filiere,
    this.subject,
    this.tag,
    this.search,
    this.sort = QuestionSort.recent,
  });

  final String? filiere;
  final String? subject;
  final String? tag;
  final String? search;
  final QuestionSort sort;

  /// Vrai si un filtre autre que le tri est posé.
  bool get hasAny =>
      filiere != null || subject != null || tag != null || search != null;

  FeedFilters withFiliere(String? value) => _copy(filiere: () => _clean(value));
  FeedFilters withSubject(String? value) => _copy(subject: () => _clean(value));
  FeedFilters withTag(String? value) => _copy(tag: () => _clean(value));
  FeedFilters withSearch(String? value) => _copy(search: () => _clean(value));
  FeedFilters withSort(QuestionSort value) => _copy(sort: value);

  /// Retire tous les filtres, garde le tri.
  FeedFilters cleared() => FeedFilters(sort: sort);

  static String? _clean(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  FeedFilters _copy({
    String? Function()? filiere,
    String? Function()? subject,
    String? Function()? tag,
    String? Function()? search,
    QuestionSort? sort,
  }) {
    return FeedFilters(
      filiere: filiere != null ? filiere() : this.filiere,
      subject: subject != null ? subject() : this.subject,
      tag: tag != null ? tag() : this.tag,
      search: search != null ? search() : this.search,
      sort: sort ?? this.sort,
    );
  }

  QuestionQuery toQuery(int page) => QuestionQuery(
        filiere: filiere,
        subject: subject,
        tag: tag,
        search: search,
        sort: sort,
        page: page,
        size: AppConstants.defaultPageSize,
      );

  @override
  List<Object?> get props => [filiere, subject, tag, search, sort];
}

/// Filtres courants du fil. Les modifier recharge le fil depuis la page 1.
final feedFiltersProvider =
    StateProvider<FeedFilters>((ref) => const FeedFilters());

/// Filtres et chiffres de la communauté (`/community/meta`).
final communityMetaProvider = FutureProvider<CommunityMeta>((ref) async {
  // Rechargé quand le compte change.
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  final result = await ref.watch(getCommunityMetaUseCaseProvider)(
    const NoParams(),
  );
  return result.fold((failure) => throw failure, (meta) => meta);
});

/// Les questions déjà chargées du fil (défilement infini).
class FeedState extends Equatable {
  const FeedState({
    required this.items,
    required this.total,
    required this.page,
    required this.totalPages,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<Question> items;
  final int total;

  /// Dernière page chargée.
  final int page;
  final int totalPages;
  final bool loadingMore;

  /// La page suivante n'a pas pu être chargée : l'écran propose de réessayer.
  final bool loadMoreFailed;

  bool get hasMore => page < totalPages;

  FeedState copyWith({bool? loadingMore, bool? loadMoreFailed}) => FeedState(
        items: items,
        total: total,
        page: page,
        totalPages: totalPages,
        loadingMore: loadingMore ?? this.loadingMore,
        loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      );

  @override
  List<Object?> get props =>
      [items, total, page, totalPages, loadingMore, loadMoreFailed];
}

/// État du fil des questions : première page, pages suivantes, rechargement.
class FeedController extends AsyncNotifier<FeedState> {
  @override
  Future<FeedState> build() async {
    // Les votes du membre font partie de la réponse : le fil dépend du compte.
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    final filters = ref.watch(feedFiltersProvider);
    final first = await _fetch(filters, 1);
    return FeedState(
      items: first.items,
      total: first.total,
      page: 1,
      totalPages: first.totalPages,
    );
  }

  Future<Paged<Question>> _fetch(FeedFilters filters, int page) async {
    final result =
        await ref.read(getQuestionsUseCaseProvider)(filters.toQuery(page));
    return result.fold((failure) => throw failure, (paged) => paged);
  }

  /// Charge la page suivante (appelé quand on approche du bas de la liste).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.loadingMore) return;
    final filters = ref.read(feedFiltersProvider);
    state = AsyncData(current.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final next = await _fetch(filters, current.page + 1);
      // Les filtres ont changé pendant l'appel : ce résultat est périmé.
      if (filters != ref.read(feedFiltersProvider)) return;
      final known = {for (final q in current.items) q.xId};
      state = AsyncData(
        FeedState(
          items: [
            ...current.items,
            ...next.items.where((q) => !known.contains(q.xId)),
          ],
          total: next.total,
          page: next.page,
          totalPages: next.totalPages,
        ),
      );
    } catch (_) {
      state = AsyncData(
        current.copyWith(loadingMore: false, loadMoreFailed: true),
      );
    }
  }

  /// Recharge les pages déjà affichées sans montrer de chargement (retour
  /// d'une question, réponse publiée depuis le fil). Un échec laisse le fil
  /// tel quel.
  Future<void> refreshSilently() async {
    final current = state.valueOrNull;
    if (current == null) {
      ref.invalidateSelf();
      return;
    }
    final filters = ref.read(feedFiltersProvider);
    try {
      final items = <Question>[];
      var total = current.total;
      var totalPages = current.totalPages;
      var page = 0;
      while (page < current.page && page < totalPages) {
        page++;
        final paged = await _fetch(filters, page);
        items.addAll(paged.items);
        total = paged.total;
        totalPages = paged.totalPages;
      }
      if (filters != ref.read(feedFiltersProvider)) return;
      state = AsyncData(
        FeedState(
          items: items,
          total: total,
          page: page < 1 ? 1 : page,
          totalPages: totalPages,
        ),
      );
    } catch (_) {
      // Le fil déjà affiché reste valable.
    }
  }

  /// Tirer pour rafraîchir : repart de la première page.
  Future<void> reload() async {
    ref.invalidateSelf();
    await future.then<void>((_) {}, onError: (_) {});
  }
}

final feedControllerProvider =
    AsyncNotifierProvider<FeedController, FeedState>(FeedController.new);
