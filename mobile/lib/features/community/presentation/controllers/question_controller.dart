import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/question.dart';
import '../providers/community_providers.dart';
import 'feed_controller.dart';

/// État de la page d'une question : la question, ses réponses, et les
/// actions qui la modifient. Chaque action renvoie `null` si elle a réussi,
/// sinon l'échec à afficher.
class QuestionController
    extends AutoDisposeFamilyAsyncNotifier<Question, String> {
  @override
  Future<Question> build(String arg) async {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return _fetch();
  }

  Future<Question> _fetch() async {
    final result = await ref.read(getQuestionUseCaseProvider)(arg);
    return result.fold((failure) => throw failure, (question) => question);
  }

  /// Recharge la question sans repasser par l'état de chargement.
  Future<void> refresh() async {
    try {
      state = AsyncData(await _fetch());
    } catch (error, stack) {
      if (!state.hasValue) state = AsyncError(error, stack);
    }
  }

  /// Le fil affiche des compteurs de cette question : on le remet à jour.
  void _refreshFeed() {
    unawaited(ref.read(feedControllerProvider.notifier).refreshSilently());
  }

  Future<Failure?> _afterChange(Failure? failure) async {
    if (failure != null) return failure;
    await refresh();
    _refreshFeed();
    return null;
  }

  Future<Failure?> postAnswer({required String body, String? imageUrl}) async {
    final result = await ref.read(postAnswerUseCaseProvider)(
      (questionXId: arg, body: body, imageUrl: imageUrl),
    );
    return _afterChange(result.getLeft().toNullable());
  }

  Future<Failure?> updateAnswer({
    required String answerXId,
    required String body,
    String? imageUrl,
  }) async {
    final result = await ref.read(updateAnswerUseCaseProvider)(
      (xId: answerXId, body: body, imageUrl: imageUrl),
    );
    return _afterChange(result.getLeft().toNullable());
  }

  Future<Failure?> deleteAnswer(String answerXId) async {
    final result = await ref.read(deleteAnswerUseCaseProvider)(answerXId);
    return _afterChange(result.getLeft().toNullable());
  }

  /// Choisit (ou retire) la meilleure réponse.
  Future<Failure?> toggleAccept(String answerXId) async {
    final result = await ref.read(toggleAcceptAnswerUseCaseProvider)(
      (questionXId: arg, answerXId: answerXId),
    );
    return _afterChange(result.getLeft().toNullable());
  }

  /// Valide (ou retire la validation d') une réponse : professeur vérifié.
  Future<Failure?> toggleEndorse(String answerXId) async {
    final result = await ref.read(toggleEndorseUseCaseProvider)(answerXId);
    return _afterChange(result.getLeft().toNullable());
  }

  /// Supprime la question ; l'écran se ferme ensuite de lui-même.
  Future<Failure?> deleteQuestion() async {
    final result = await ref.read(deleteQuestionUseCaseProvider)(arg);
    final failure = result.getLeft().toNullable();
    if (failure == null) _refreshFeed();
    return failure;
  }
}

final questionControllerProvider = AsyncNotifierProvider.autoDispose
    .family<QuestionController, Question, String>(QuestionController.new);
