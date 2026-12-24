import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/community_enums.dart';
import '../entities/community_misc.dart';
import '../entities/likes.dart';
import '../repositories/community_repository.dart';

/// [currentVote] : vote actuel du membre ; [direction] : 1 pour 👍, -1 pour
/// « Pas utile ».
typedef CastVoteParams = ({
  PostType type,
  String xId,
  int currentVote,
  int direction,
});

/// Use Case : voter. Réappuyer sur son choix le retire (valeur 0).
class CastVoteUseCase implements UseCase<VoteResult, CastVoteParams> {
  const CastVoteUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, VoteResult>> call(CastVoteParams params) {
    return _repository.vote(
      type: params.type,
      xId: params.xId,
      value: nextVoteValue(
        current: params.currentVote,
        direction: params.direction,
      ),
    );
  }
}

typedef PostTarget = ({PostType type, String xId});

/// Use Case : la liste complète de ceux qui ont trouvé ça utile.
class GetLikersUseCase implements UseCase<LikersList, PostTarget> {
  const GetLikersUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, LikersList>> call(PostTarget params) =>
      _repository.getLikers(params.type, params.xId);
}

/// Use Case : les commentaires d'une question ou d'une réponse.
class GetCommentsUseCase implements UseCase<List<PostComment>, PostTarget> {
  const GetCommentsUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, List<PostComment>>> call(PostTarget params) =>
      _repository.getComments(params.type, params.xId);
}

/// Défaut d'un commentaire (2 à 600 caractères), ou `null`.
String? commentProblem(String body) {
  final length = body.trim().length;
  if (length < AppConstants.commentMin) return 'Commentaire trop court.';
  if (length > AppConstants.commentMax) {
    return 'Un commentaire fait ${AppConstants.commentMax} caractères au plus.';
  }
  return null;
}

typedef PostCommentParams = ({PostType type, String xId, String body});

/// Use Case : commenter une question ou une réponse.
class PostCommentUseCase implements UseCase<CommentPosted, PostCommentParams> {
  const PostCommentUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, CommentPosted>> call(PostCommentParams params) async {
    final problem = commentProblem(params.body);
    if (problem != null) return Left(ValidationFailure(problem));
    return _repository.postComment(
      type: params.type,
      xId: params.xId,
      body: params.body.trim(),
    );
  }
}

/// Use Case : supprimer son commentaire ; renvoie le nouveau total.
class DeleteCommentUseCase implements UseCase<int, String> {
  const DeleteCommentUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, int>> call(String params) =>
      _repository.deleteComment(params);
}

typedef ReportParams = ({
  ReportTarget target,
  String xId,
  ReportReason reason,
  String? details,
});

/// Use Case : signaler un contenu à la modération. Renvoie `true` si le
/// contenu est masqué en attendant.
class ReportContentUseCase implements UseCase<bool, ReportParams> {
  const ReportContentUseCase(this._repository);

  final CommunityRepository _repository;

  @override
  Future<Either<Failure, bool>> call(ReportParams params) async {
    if (!params.reason.isOfferedFor(params.target)) {
      return const Left(
        ValidationFailure('Ce motif ne s’applique pas à ce contenu.'),
      );
    }
    final details = params.details?.trim() ?? '';
    if (details.length > 500) {
      return const Left(
        ValidationFailure('Les précisions font 500 caractères au plus.'),
      );
    }
    return _repository.report(
      target: params.target,
      xId: params.xId,
      reason: params.reason,
      details: details.isEmpty ? null : details,
    );
  }
}
