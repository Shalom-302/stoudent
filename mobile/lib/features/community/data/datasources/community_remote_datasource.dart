import 'package:dio/dio.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/question_draft.dart';
import '../models/community_models.dart';

/// Contrat de la source de données de la communauté. Son jumeau simulé est
/// `CommunityMockDataSource` (`community_mock_datasource.dart`).
abstract interface class CommunityRemoteDataSource {
  Future<CommunityMeta> getMeta();
  Future<Paged<Question>> getQuestions(QuestionQuery query);
  Future<Question> getQuestion(String xId);
  Future<String> askQuestion(QuestionDraft draft);
  Future<void> updateQuestion(String xId, QuestionDraft draft);
  Future<void> deleteQuestion(String xId);
  Future<String> postAnswer({
    required String questionXId,
    required String body,
    String? imageUrl,
  });
  Future<void> updateAnswer({
    required String xId,
    required String body,
    String? imageUrl,
  });
  Future<void> deleteAnswer(String xId);
  Future<void> toggleAccept({
    required String questionXId,
    required String answerXId,
  });
  Future<int> shareQuestion(String xId);
  Future<ThanksResult> toggleThanks(String answerXId);
  Future<bool> toggleEndorse(String answerXId);
  Future<VoteResult> vote({
    required PostType type,
    required String xId,
    required int value,
  });
  Future<LikersList> getLikers(PostType type, String xId);
  Future<List<PostComment>> getComments(PostType type, String xId);
  Future<CommentPosted> postComment({
    required PostType type,
    required String xId,
    required String body,
  });
  Future<int> deleteComment(String xId);
  Future<String> uploadImage(String filePath);
  Future<bool> report({
    required ReportTarget target,
    required String xId,
    required ReportReason reason,
    String? details,
  });
}

/// Implémentation réelle : l'API de STOODENT (`/api/v1/community/…`).
class CommunityRemoteDataSourceImpl implements CommunityRemoteDataSource {
  CommunityRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  /// Exécute [request] et traduit une erreur Dio en exception de la couche
  /// DATA (message français du serveur conservé).
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<CommunityMeta> getMeta() => _guard(() async {
        final response = await _dio.get(ApiEndpoints.communityMeta);
        return CommunityMetaModel.fromJson(response.data);
      });

  @override
  Future<Paged<Question>> getQuestions(QuestionQuery query) => _guard(() async {
        String? clean(String? value) {
          final text = value?.trim() ?? '';
          return text.isEmpty ? null : text;
        }

        final search = clean(query.search);
        final response = await _dio.get(
          ApiEndpoints.questions,
          queryParameters: {
            if (clean(query.filiere) != null) 'filiere': clean(query.filiere),
            if (clean(query.subject) != null) 'subject': clean(query.subject),
            if (clean(query.tag) != null) 'tag': clean(query.tag),
            if (search != null)
              'q': search.length > 200 ? search.substring(0, 200) : search,
            'sort': query.sort.apiValue,
            'page': query.page,
            'size': query.size,
          },
        );
        return QuestionModel.pageFromJson(response.data);
      });

  @override
  Future<Question> getQuestion(String xId) => _guard(() async {
        final response = await _dio.get(ApiEndpoints.question(xId));
        return QuestionModel.fromJson(response.data);
      });

  @override
  Future<String> askQuestion(QuestionDraft draft) => _guard(() async {
        final response = await _dio.post(
          ApiEndpoints.questions,
          data: QuestionModel.draftToJson(draft),
        );
        return '${jsonMap(response.data)['x_id'] ?? ''}';
      });

  @override
  Future<void> updateQuestion(String xId, QuestionDraft draft) =>
      _guard(() async {
        await _dio.patch(
          ApiEndpoints.question(xId),
          data: QuestionModel.draftToJson(draft),
        );
      });

  @override
  Future<void> deleteQuestion(String xId) => _guard(() async {
        await _dio.delete(ApiEndpoints.question(xId));
      });

  @override
  Future<String> postAnswer({
    required String questionXId,
    required String body,
    String? imageUrl,
  }) =>
      _guard(() async {
        final response = await _dio.post(
          ApiEndpoints.questionAnswers(questionXId),
          data: {'body': body, 'image_url': imageUrl},
        );
        return '${jsonMap(response.data)['x_id'] ?? ''}';
      });

  @override
  Future<void> updateAnswer({
    required String xId,
    required String body,
    String? imageUrl,
  }) =>
      _guard(() async {
        // `image_url: null` retire la photo.
        await _dio.patch(
          ApiEndpoints.answer(xId),
          data: {'body': body, 'image_url': imageUrl},
        );
      });

  @override
  Future<void> deleteAnswer(String xId) => _guard(() async {
        await _dio.delete(ApiEndpoints.answer(xId));
      });

  @override
  Future<void> toggleAccept({
    required String questionXId,
    required String answerXId,
  }) =>
      _guard(() async {
        await _dio.post(ApiEndpoints.acceptAnswer(questionXId, answerXId));
      });

  @override
  Future<int> shareQuestion(String xId) => _guard(() async {
        final response = await _dio.post(ApiEndpoints.shareQuestion(xId));
        return jsonInt(jsonMap(response.data)['share_count']);
      });

  @override
  Future<ThanksResult> toggleThanks(String answerXId) => _guard(() async {
        final response = await _dio.post(ApiEndpoints.thankAnswer(answerXId));
        final map = jsonMap(response.data);
        return ThanksResult(
          thanksCount: jsonInt(map['thanks_count']),
          thanked: map['thanked'] == true,
        );
      });

  @override
  Future<bool> toggleEndorse(String answerXId) => _guard(() async {
        final response = await _dio.post(ApiEndpoints.endorseAnswer(answerXId));
        return jsonMap(response.data)['teacher_endorsed'] == true;
      });

  @override
  Future<VoteResult> vote({
    required PostType type,
    required String xId,
    required int value,
  }) =>
      _guard(() async {
        final response = await _dio.post(
          ApiEndpoints.votes,
          data: {
            'target_type': type.apiValue,
            'target_x_id': xId,
            'value': value,
          },
        );
        final map = jsonMap(response.data);
        return VoteResult(
          score: jsonInt(map['score']),
          myVote: jsonInt(map['my_vote']).clamp(-1, 1),
        );
      });

  @override
  Future<LikersList> getLikers(PostType type, String xId) => _guard(() async {
        final response =
            await _dio.get(ApiEndpoints.likers(type.apiValue, xId));
        final map = jsonMap(response.data);
        final items = [
          for (final item in jsonList(map['items'])) AuthorModel.fromJson(item),
        ];
        final total = jsonInt(map['total']);
        return LikersList(
          total: total < items.length ? items.length : total,
          items: items,
        );
      });

  @override
  Future<List<PostComment>> getComments(PostType type, String xId) =>
      _guard(() async {
        final response =
            await _dio.get(ApiEndpoints.commentsOf(type.apiValue, xId));
        return [
          for (final item in jsonList(jsonMap(response.data)['items']))
            PostCommentModel.fromJson(item),
        ];
      });

  @override
  Future<CommentPosted> postComment({
    required PostType type,
    required String xId,
    required String body,
  }) =>
      _guard(() async {
        final response = await _dio.post(
          ApiEndpoints.comments,
          data: {
            'target_type': type.apiValue,
            'target_x_id': xId,
            'body': body,
          },
        );
        final map = jsonMap(response.data);
        return CommentPosted(
          comment: PostCommentModel.fromJson(map['comment']),
          commentCount: jsonInt(map['comment_count']),
        );
      });

  @override
  Future<int> deleteComment(String xId) => _guard(() async {
        final response = await _dio.delete(ApiEndpoints.comment(xId));
        return jsonInt(jsonMap(response.data)['comment_count']);
      });

  @override
  Future<String> uploadImage(String filePath) => _guard(() async {
        final name = filePath.split(RegExp(r'[\\/]')).last;
        final form = FormData.fromMap({
          'file': await MultipartFile.fromFile(filePath, filename: name),
        });
        final response = await _dio.post(
          ApiEndpoints.uploads,
          data: form,
          options: Options(
            sendTimeout: AppEnvironment.uploadTimeout,
            receiveTimeout: AppEnvironment.uploadTimeout,
          ),
        );
        return '${jsonMap(response.data)['image_url'] ?? ''}';
      });

  @override
  Future<bool> report({
    required ReportTarget target,
    required String xId,
    required ReportReason reason,
    String? details,
  }) =>
      _guard(() async {
        final response = await _dio.post(
          ApiEndpoints.reports,
          data: {
            'target_type': target.apiValue,
            'target_x_id': xId,
            'reason': reason.apiValue,
            if (details != null && details.isNotEmpty) 'details': details,
          },
        );
        return jsonMap(response.data)['hidden'] == true;
      });
}
