import 'package:equatable/equatable.dart';

import 'author.dart';
import 'community_enums.dart';

/// Une page d'une liste paginée de l'API.
class Paged<T> extends Equatable {
  const Paged({
    required this.items,
    required this.total,
    required this.page,
    required this.size,
    required this.totalPages,
  });

  final List<T> items;
  final int total;
  final int page;
  final int size;
  final int totalPages;

  bool get hasMore => page < totalPages;

  @override
  List<Object?> get props => [items, total, page, size, totalPages];
}

/// Filtres et pagination du fil (`GET /community/questions`).
class QuestionQuery extends Equatable {
  const QuestionQuery({
    this.filiere,
    this.subject,
    this.tag,
    this.search,
    this.sort = QuestionSort.recent,
    this.page = 1,
    this.size = 20,
  });

  final String? filiere;
  final String? subject;
  final String? tag;

  /// Recherche plein texte (`q`, 200 caractères au plus).
  final String? search;
  final QuestionSort sort;
  final int page;
  final int size;

  @override
  List<Object?> get props => [filiere, subject, tag, search, sort, page, size];
}

/// Commentaire court sous une question ou une réponse.
class PostComment extends Equatable {
  const PostComment({
    required this.xId,
    required this.body,
    required this.createdAt,
    required this.author,
    this.isMine = false,
  });

  final String xId;
  final String body;
  final DateTime createdAt;
  final Author author;
  final bool isMine;

  @override
  List<Object?> get props => [xId, body, createdAt, author, isMine];
}

/// Un tag et le nombre de questions qui le portent.
class TagCount extends Equatable {
  const TagCount(this.name, this.count);

  final String name;
  final int count;

  @override
  List<Object?> get props => [name, count];
}

/// Listes de filtres et chiffres de la communauté (`GET /community/meta`).
class CommunityMeta extends Equatable {
  const CommunityMeta({
    this.filieres = const [],
    this.subjects = const [],
    this.tags = const [],
    this.questionCount = 0,
    this.answerCount = 0,
    this.memberCount = 0,
  });

  final List<String> filieres;
  final List<String> subjects;
  final List<TagCount> tags;
  final int questionCount;
  final int answerCount;
  final int memberCount;

  @override
  List<Object?> get props =>
      [filieres, subjects, tags, questionCount, answerCount, memberCount];
}

/// Réponse du serveur à un vote.
class VoteResult extends Equatable {
  const VoteResult({required this.score, required this.myVote});

  final int score;
  final int myVote;

  @override
  List<Object?> get props => [score, myVote];
}

/// Réponse du serveur à un « Merci ».
class ThanksResult extends Equatable {
  const ThanksResult({required this.thanksCount, required this.thanked});

  final int thanksCount;
  final bool thanked;

  @override
  List<Object?> get props => [thanksCount, thanked];
}

/// Ceux qui ont trouvé une publication utile.
class LikersList extends Equatable {
  const LikersList({required this.total, required this.items});

  final int total;
  final List<Author> items;

  @override
  List<Object?> get props => [total, items];
}

/// Commentaire publié et nouveau total de la publication.
class CommentPosted extends Equatable {
  const CommentPosted({required this.comment, required this.commentCount});

  final PostComment comment;
  final int commentCount;

  @override
  List<Object?> get props => [comment, commentCount];
}
