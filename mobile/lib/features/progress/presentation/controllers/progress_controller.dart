import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/progress.dart';
import '../providers/progress_providers.dart';

/// Progression et badges du membre connecté (accueil et écran Progression).
class ProgressController extends AsyncNotifier<ProgressOverview> {
  @override
  Future<ProgressOverview> build() async {
    final userId =
        ref.watch(authControllerProvider.select((s) => s.user?.id));
    // Session fermée : aucun appel.
    if (userId == null) throw const AuthFailure();
    return _fetch();
  }

  Future<ProgressOverview> _fetch() async {
    final result = await ref
        .read(getProgressOverviewUseCaseProvider)
        .call(const NoParams());
    return result.match((failure) => throw failure, (overview) => overview);
  }

  /// Tirer pour rafraîchir : un échec ne chasse pas ce qui est affiché.
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_fetch);
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  /// « Réessayer » après une erreur : repasse par le chargement.
  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final progressControllerProvider =
    AsyncNotifierProvider<ProgressController, ProgressOverview>(
  ProgressController.new,
);
