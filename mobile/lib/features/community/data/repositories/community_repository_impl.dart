import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/question_draft.dart';
import '../../domain/repositories/community_repository.dart';
import '../datasources/community_remote_datasource.dart';

/// Dépôt de la communauté : délègue à la *datasource* (réelle ou simulée)
/// et convertit les exceptions en `Failure`.
class CommunityRepositoryImpl implements CommunityRepository {
  CommunityRepositoryImpl(this._remote);

  final CommunityRemoteDataSource _remote;

  Future<Either<Failure, Unit>> _unit(Future<void> Function() action) {
    return guardRepository(() async {
      await action();
      return unit;
    });
  }

  @override
  Future<Either<Failure, CommunityMeta>> getMeta() =>
      guardRepository(_remote.getMeta);

  @override
  Future<Either<Failure, Paged<Question>>> getQuestions(QuestionQuery query) =>
      guardRepository(() => _remote.getQuestions(query));

  @override
  Future<Either<Failure, Question>> getQuestion(String xId) =>
      guardRepository(() => _remote.getQuestion(xId));

  @override
  Future<Either<Failure, String>> askQuestion(QuestionDraft draft) =>
      guardRepository(() => _remote.askQuestion(draft));

  @override
  Future<Either<Failure, Unit>> updateQuestion(
    String xId,
    QuestionDraft draft,
  ) =>
      _unit(() => _remote.updateQuestion(xId, draft));

  @override
  Future<Either<Failure, Unit>> deleteQuestion(String xId) =>
      _unit(() => _remote.deleteQuestion(xId));

  @override
  Future<Either<Failure, String>> postAnswer({
    required String questionXId,
    required String body,
    String? imageUrl,
  }) =>
      guardRepository(
        () => _remote.postAnswer(
          questionXId: questionXId,
          body: body,
          imageUrl: imageUrl,
        ),
      );

  @override
  Future<Either<Failure, Unit>> updateAnswer({
    required String xId,
    required String body,
    String? imageUrl,
  }) =>
      _unit(
        () => _remote.updateAnswer(xId: xId, body: body, imageUrl: imageUrl),
      );

  @override
  Future<Either<Failure, Unit>> deleteAnswer(String xId) =>
      _unit(() => _remote.deleteAnswer(xId));

  @override
  Future<Either<Failure, Unit>> toggleAccept({
    required String questionXId,
    required String answerXId,
  }) =>
      _unit(
        () => _remote.toggleAccept(
          questionXId: questionXId,
          answerXId: answerXId,
        ),
      );

  @override
  Future<Either<Failure, int>> shareQuestion(String xId) =>
      guardRepository(() => _remote.shareQuestion(xId));

  @override
  Future<Either<Failure, ThanksResult>> toggleThanks(String answerXId) =>
      guardRepository(() => _remote.toggleThanks(answerXId));

  @override
  Future<Either<Failure, bool>> toggleEndorse(String answerXId) =>
      guardRepository(() => _remote.toggleEndorse(answerXId));

  @override
  Future<Either<Failure, VoteResult>> vote({
    required PostType type,
    required String xId,
    required int value,
  }) =>
      guardRepository(() => _remote.vote(type: type, xId: xId, value: value));

  @override
  Future<Either<Failure, LikersList>> getLikers(PostType type, String xId) =>
      guardRepository(() => _remote.getLikers(type, xId));

  @override
  Future<Either<Failure, List<PostComment>>> getComments(
    PostType type,
    String xId,
  ) =>
      guardRepository(() => _remote.getComments(type, xId));

  @override
  Future<Either<Failure, CommentPosted>> postComment({
    required PostType type,
    required String xId,
    required String body,
  }) =>
      guardRepository(
        () => _remote.postComment(type: type, xId: xId, body: body),
      );

  @override
  Future<Either<Failure, int>> deleteComment(String xId) =>
      guardRepository(() => _remote.deleteComment(xId));

  @override
  Future<Either<Failure, String>> uploadImage(String filePath) =>
      guardRepository(() => _remote.uploadImage(filePath));

  @override
  Future<Either<Failure, bool>> report({
    required ReportTarget target,
    required String xId,
    required ReportReason reason,
    String? details,
  }) =>
      guardRepository(
        () => _remote.report(
          target: target,
          xId: xId,
          reason: reason,
          details: details,
        ),
      );
}
