import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/community_enums.dart';
import '../entities/community_misc.dart';
import '../entities/question.dart';
import '../entities/question_draft.dart';

/// Contrat du dépôt de la communauté (questions, réponses, votes,
/// commentaires, photos, signalements).
abstract interface class CommunityRepository {
  Future<Either<Failure, CommunityMeta>> getMeta();

  Future<Either<Failure, Paged<Question>>> getQuestions(QuestionQuery query);

  /// Compte une vue.
  Future<Either<Failure, Question>> getQuestion(String xId);

  /// Renvoie le `x_id` de la question créée.
  Future<Either<Failure, String>> askQuestion(QuestionDraft draft);

  Future<Either<Failure, Unit>> updateQuestion(String xId, QuestionDraft draft);

  Future<Either<Failure, Unit>> deleteQuestion(String xId);

  /// Renvoie le `x_id` de la réponse créée.
  Future<Either<Failure, String>> postAnswer({
    required String questionXId,
    required String body,
    String? imageUrl,
  });

  Future<Either<Failure, Unit>> updateAnswer({
    required String xId,
    required String body,
    String? imageUrl,
  });

  Future<Either<Failure, Unit>> deleteAnswer(String xId);

  /// Choisit (ou retire) la meilleure réponse.
  Future<Either<Failure, Unit>> toggleAccept({
    required String questionXId,
    required String answerXId,
  });

  /// Renvoie le nouveau nombre de partages.
  Future<Either<Failure, int>> shareQuestion(String xId);

  Future<Either<Failure, ThanksResult>> toggleThanks(String answerXId);

  /// Renvoie `true` si la réponse est désormais validée par un professeur.
  Future<Either<Failure, bool>> toggleEndorse(String answerXId);

  Future<Either<Failure, VoteResult>> vote({
    required PostType type,
    required String xId,
    required int value,
  });

  Future<Either<Failure, LikersList>> getLikers(PostType type, String xId);

  Future<Either<Failure, List<PostComment>>> getComments(
    PostType type,
    String xId,
  );

  Future<Either<Failure, CommentPosted>> postComment({
    required PostType type,
    required String xId,
    required String body,
  });

  /// Renvoie le nouveau nombre de commentaires de la publication.
  Future<Either<Failure, int>> deleteComment(String xId);

  /// Envoie la photo située à [filePath] ; renvoie son chemin côté serveur.
  Future<Either<Failure, String>> uploadImage(String filePath);

  /// Renvoie `true` si le contenu est masqué en attendant la modération.
  Future<Either<Failure, bool>> report({
    required ReportTarget target,
    required String xId,
    required ReportReason reason,
    String? details,
  });
}
