import 'package:equatable/equatable.dart';

import 'author.dart';
import 'likes.dart';

/// Une réponse. Dans le fil (`top_answer`) seul [excerpt] est servi ; sur la
/// page de la question, [body] et [edited] le sont aussi.
class Answer extends Equatable {
  const Answer({
    required this.xId,
    required this.excerpt,
    required this.author,
    required this.createdAt,
    this.body = '',
    this.imageUrl,
    this.score = 0,
    this.isAccepted = false,
    this.teacherEndorsed = false,
    this.thanksCount = 0,
    this.commentCount = 0,
    this.likers = const [],
    this.likeCount = 0,
    this.myVote = 0,
    this.myThanks = false,
    this.isMine = false,
    this.edited = false,
  });

  final String xId;
  final String excerpt;
  final String body;

  /// Chemin `/api/v1/community/uploads/<nom>` (voir `AppEnvironment.mediaUrl`).
  final String? imageUrl;
  final int score;

  /// Choisie comme meilleure réponse par l'auteur de la question.
  final bool isAccepted;

  /// Validée par un professeur vérifié.
  final bool teacherEndorsed;
  final int thanksCount;
  final int commentCount;
  final DateTime createdAt;
  final Author author;
  final List<String> likers;
  final int likeCount;
  final int myVote;
  final bool myThanks;
  final bool isMine;
  final bool edited;

  Likes get likes => Likes(
        score: score,
        myVote: myVote,
        likers: likers,
        likeCount: likeCount,
      );

  @override
  List<Object?> get props => [
        xId,
        excerpt,
        body,
        imageUrl,
        score,
        isAccepted,
        teacherEndorsed,
        thanksCount,
        commentCount,
        createdAt,
        author,
        likers,
        likeCount,
        myVote,
        myThanks,
        isMine,
        edited,
      ];
}

/// Une question. Dans le fil, [body] est vide et [answers] aussi (seule
/// [topAnswer] est servie) ; la page de la question reçoit tout.
class Question extends Equatable {
  const Question({
    required this.xId,
    required this.title,
    required this.excerpt,
    required this.filiere,
    required this.author,
    required this.createdAt,
    this.body = '',
    this.subject,
    this.tags = const [],
    this.imageUrl,
    this.score = 0,
    this.answerCount = 0,
    this.viewCount = 0,
    this.shareCount = 0,
    this.commentCount = 0,
    this.hasAccepted = false,
    this.likers = const [],
    this.likeCount = 0,
    this.myVote = 0,
    this.isMine = false,
    this.topAnswer,
    this.edited = false,
    this.answers = const [],
  });

  final String xId;
  final String title;
  final String excerpt;
  final String body;
  final String filiere;
  final String? subject;
  final List<String> tags;
  final String? imageUrl;
  final int score;
  final int answerCount;
  final int viewCount;
  final int shareCount;
  final int commentCount;
  final bool hasAccepted;
  final DateTime createdAt;
  final Author author;
  final List<String> likers;
  final int likeCount;
  final int myVote;
  final bool isMine;

  /// La meilleure réponse, sinon la mieux notée.
  final Answer? topAnswer;
  final bool edited;

  /// Acceptée d'abord, puis validée par un professeur, puis par score.
  final List<Answer> answers;

  Likes get likes => Likes(
        score: score,
        myVote: myVote,
        likers: likers,
        likeCount: likeCount,
      );

  /// L'auteur ne peut supprimer sa question que tant qu'elle est sans réponse.
  bool get canDelete => isMine && answerCount == 0;

  @override
  List<Object?> get props => [
        xId,
        title,
        excerpt,
        body,
        filiere,
        subject,
        tags,
        imageUrl,
        score,
        answerCount,
        viewCount,
        shareCount,
        commentCount,
        hasAccepted,
        createdAt,
        author,
        likers,
        likeCount,
        myVote,
        isMine,
        topAnswer,
        edited,
        answers,
      ];
}
