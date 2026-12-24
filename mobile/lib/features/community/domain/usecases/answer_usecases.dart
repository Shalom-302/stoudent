import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/community_misc.dart';
import '../repositories/community_repository.dart';

/// Défaut du texte d'une réponse (bornes du serveur), ou `null`.
String? answerBodyProblem(String body) {
  final length = body.trim().length;
  if (length < AppConstants.postBodyMin) {
    return 'Une réponse fait au moins ${AppConstants.postBodyMin} caractères.';
  }
  if (length > AppConstants.postBodyMax) {
    return 'Ta réponse est trop longue '
        '(${AppConstants.postBodyMax} caractères au plus).';
  }
  return null;
}

typedef PostAnswerParams = ({String questionXId, String body, String? imageUrl});

/// Use Case : répondre à une question (texte et photo facultative).
class PostAnswerUseCase implements UseCase<String, PostAnswerParams> {
  const PostAnswerUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, String>> call(PostAnswerParams params) async {
    final problem = answerBodyProblem(params.body);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.postAnswer(
      questionXId: params.questionXId,
      body: params.body.trim(),
      imageUrl: params.imageUrl,
    );
  }
}

typedef UpdateAnswerParams = ({String xId, String body, String? imageUrl});

/// Use Case : modifier sa réponse (`imageUrl` nul retire la photo).
class UpdateAnswerUseCase implements UseCase<Unit, UpdateAnswerParams> {
  const UpdateAnswerUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(UpdateAnswerParams params) async {
    final problem = answerBodyProblem(params.body);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.updateAnswer(
      xId: params.xId,
      body: params.body.trim(),
      imageUrl: params.imageUrl,
    );
  }
}

/// Use Case : supprimer sa réponse.
class DeleteAnswerUseCase implements UseCase<Unit, String> {
  const DeleteAnswerUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.deleteAnswer(params);
}

typedef AcceptAnswerParams = ({String questionXId, String answerXId});

/// Use Case : choisir (ou retirer) la meilleure réponse de sa question.
class ToggleAcceptAnswerUseCase implements UseCase<Unit, AcceptAnswerParams> {
  const ToggleAcceptAnswerUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(AcceptAnswerParams params) =>
      _repository.toggleAccept(
        questionXId: params.questionXId,
        answerXId: params.answerXId,
      );
}

/// Use Case : dire (ou retirer) « Merci » à l'auteur d'une réponse.
class ToggleThanksUseCase implements UseCase<ThanksResult, String> {
  const ToggleThanksUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, ThanksResult>> call(String params) =>
      _repository.toggleThanks(params);
}

/// Use Case : valider (ou retirer la validation d') une réponse, réservé
/// aux professeurs vérifiés et aux administrateurs.
class ToggleEndorseUseCase implements UseCase<bool, String> {
  const ToggleEndorseUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, bool>> call(String params) =>
      _repository.toggleEndorse(params);
}
