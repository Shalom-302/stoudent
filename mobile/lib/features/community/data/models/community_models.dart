import '../../../../core/utils/api_date.dart';
import '../../domain/entities/author.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/question_draft.dart';

/// Lecture tolérante du JSON de l'API communauté : un champ absent prend sa
/// valeur neutre plutôt que de faire échouer tout l'écran.

Map<String, dynamic> jsonMap(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<dynamic> jsonList(dynamic value) => value is List ? value : const [];

int jsonInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? 0;

String? jsonText(dynamic value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

List<String> jsonStrings(dynamic value) =>
    [for (final item in jsonList(value)) if (item != null) '$item'];

class AuthorModel {
  const AuthorModel._();

  static Author fromJson(dynamic json) {
    final map = jsonMap(json);
    return Author(
      pseudo: jsonText(map['pseudo']) ?? 'Membre',
      filiere: jsonText(map['filiere']),
      level: jsonText(map['level']),
      reputation: jsonInt(map['reputation']),
      isTeacher: map['is_teacher'] == true,
    );
  }
}

class AnswerModel {
  const AnswerModel._();

  static Answer fromJson(dynamic json) {
    final map = jsonMap(json);
    final body = map['body'] is String ? map['body'] as String : '';
    return Answer(
      xId: '${map['x_id'] ?? ''}',
      excerpt: map['excerpt'] is String ? map['excerpt'] as String : body,
      body: body,
      imageUrl: jsonText(map['image_url']),
      score: jsonInt(map['score']),
      isAccepted: map['is_accepted'] == true,
      teacherEndorsed: map['teacher_endorsed'] == true,
      thanksCount: jsonInt(map['thanks_count']),
      commentCount: jsonInt(map['comment_count']),
      createdAt: parseApiDate(map['created_time']) ?? DateTime.now(),
      author: AuthorModel.fromJson(map['author']),
      likers: jsonStrings(map['likers']),
      likeCount: jsonInt(map['like_count']),
      myVote: jsonInt(map['my_vote']).clamp(-1, 1),
      myThanks: map['my_thanks'] == true,
      isMine: map['is_mine'] == true,
      edited: map['edited'] == true,
    );
  }
}

class QuestionModel {
  const QuestionModel._();

  static Question fromJson(dynamic json) {
    final map = jsonMap(json);
    final body = map['body'] is String ? map['body'] as String : '';
    return Question(
      xId: '${map['x_id'] ?? ''}',
      title: '${map['title'] ?? ''}',
      excerpt: map['excerpt'] is String ? map['excerpt'] as String : body,
      body: body,
      filiere: '${map['filiere'] ?? ''}',
      subject: jsonText(map['subject']),
      tags: jsonStrings(map['tags']),
      imageUrl: jsonText(map['image_url']),
      score: jsonInt(map['score']),
      answerCount: jsonInt(map['answer_count']),
      viewCount: jsonInt(map['view_count']),
      shareCount: jsonInt(map['share_count']),
      commentCount: jsonInt(map['comment_count']),
      hasAccepted: map['has_accepted'] == true,
      createdAt: parseApiDate(map['created_time']) ?? DateTime.now(),
      author: AuthorModel.fromJson(map['author']),
      likers: jsonStrings(map['likers']),
      likeCount: jsonInt(map['like_count']),
      myVote: jsonInt(map['my_vote']).clamp(-1, 1),
      isMine: map['is_mine'] == true,
      topAnswer: map['top_answer'] is Map
          ? AnswerModel.fromJson(map['top_answer'])
          : null,
      edited: map['edited'] == true,
      answers: [
        for (final item in jsonList(map['answers'])) AnswerModel.fromJson(item),
      ],
    );
  }

  static Paged<Question> pageFromJson(dynamic json) {
    final map = jsonMap(json);
    final items = [
      for (final item in jsonList(map['items'])) fromJson(item),
    ];
    final page = jsonInt(map['page']);
    final totalPages = jsonInt(map['total_pages']);
    return Paged<Question>(
      items: items,
      total: jsonInt(map['total']),
      page: page < 1 ? 1 : page,
      size: jsonInt(map['size']),
      totalPages: totalPages < 1 ? 1 : totalPages,
    );
  }

  /// Corps de `POST` et `PATCH /community/questions`. `image_url` est
  /// toujours envoyé : `null` retire la photo lors d'une modification.
  static Map<String, dynamic> draftToJson(QuestionDraft draft) {
    final subject = draft.subject?.trim() ?? '';
    return {
      'title': draft.title.trim(),
      'body': draft.body.trim(),
      'filiere': draft.filiere.trim(),
      'subject': subject.isEmpty ? null : subject,
      'tags': draft.tags,
      'image_url': draft.imageUrl,
    };
  }
}

class PostCommentModel {
  const PostCommentModel._();

  static PostComment fromJson(dynamic json) {
    final map = jsonMap(json);
    return PostComment(
      xId: '${map['x_id'] ?? ''}',
      body: '${map['body'] ?? ''}',
      createdAt: parseApiDate(map['created_time']) ?? DateTime.now(),
      author: AuthorModel.fromJson(map['author']),
      isMine: map['is_mine'] == true,
    );
  }
}

class CommunityMetaModel {
  const CommunityMetaModel._();

  static CommunityMeta fromJson(dynamic json) {
    final map = jsonMap(json);
    final stats = jsonMap(map['stats']);
    return CommunityMeta(
      filieres: jsonStrings(map['filieres']),
      subjects: jsonStrings(map['subjects']),
      tags: [
        for (final item in jsonList(map['tags']))
          TagCount('${jsonMap(item)['name'] ?? ''}', jsonInt(jsonMap(item)['count'])),
      ],
      questionCount: jsonInt(stats['questions']),
      answerCount: jsonInt(stats['answers']),
      memberCount: jsonInt(stats['members']),
    );
  }
}
