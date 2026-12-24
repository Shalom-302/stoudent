import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/community_misc.dart';
import '../entities/question.dart';
import '../entities/question_draft.dart';
import '../repositories/community_repository.dart';

/// Use Case : filtres et chiffres de la communauté.
class GetCommunityMetaUseCase implements UseCase<CommunityMeta, NoParams> {
  const GetCommunityMetaUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, CommunityMeta>> call(NoParams params) =>
      _repository.getMeta();
}

/// Use Case : une page du fil des questions.
class GetQuestionsUseCase implements UseCase<Paged<Question>, QuestionQuery> {
  const GetQuestionsUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Paged<Question>>> call(QuestionQuery params) =>
      _repository.getQuestions(params);
}

/// Use Case : une question et ses réponses (compte une vue).
class GetQuestionUseCase implements UseCase<Question, String> {
  const GetQuestionUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Question>> call(String params) =>
      _repository.getQuestion(params);
}

/// Use Case : poser une question. Les bornes du serveur sont vérifiées
/// avant l'envoi ; renvoie le `x_id` créé.
class AskQuestionUseCase implements UseCase<String, QuestionDraft> {
  const AskQuestionUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, String>> call(QuestionDraft params) async {
    final problem = params.problem;
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.askQuestion(params);
  }
}

typedef UpdateQuestionParams = ({String xId, QuestionDraft draft});

/// Use Case : modifier sa question.
class UpdateQuestionUseCase implements UseCase<Unit, UpdateQuestionParams> {
  const UpdateQuestionUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(UpdateQuestionParams params) async {
    final problem = params.draft.problem;
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.updateQuestion(params.xId, params.draft);
  }
}

/// Use Case : supprimer sa question (tant qu'elle n'a aucune réponse).
class DeleteQuestionUseCase implements UseCase<Unit, String> {
  const DeleteQuestionUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(String params) =>
      _repository.deleteQuestion(params);
}

/// Use Case : compter un partage (à chaque appui sur « Partager »).
class ShareQuestionUseCase implements UseCase<int, String> {
  const ShareQuestionUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, int>> call(String params) =>
      _repository.shareQuestion(params);
}

/// Texte envoyé sur WhatsApp pour partager une question.
String questionShareText({required String title, required String xId}) =>
    '$title — réponds sur STOODENT : ${AppConstants.questionShareUrl(xId)}';

/// Lien `wa.me` qui ouvre WhatsApp avec le texte de partage prêt à envoyer.
Uri questionShareUri({required String title, required String xId}) => Uri.parse(
      'https://wa.me/?text='
      '${Uri.encodeComponent(questionShareText(title: title, xId: xId))}',
    );

/// Use Case : envoyer la photo d'un exercice ; renvoie son chemin serveur.
class UploadImageUseCase implements UseCase<String, String> {
  const UploadImageUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, String>> call(String params) =>
      _repository.uploadImage(params);
}
