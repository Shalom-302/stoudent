import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_community.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../domain/entities/author.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/question_draft.dart';
import 'community_remote_datasource.dart';

/// Jumeau SIMULÉ de [CommunityRemoteDataSourceImpl] : lit et modifie le
/// magasin en mémoire, avec les mêmes règles que le serveur (on ne vote pas
/// pour soi, seul l'auteur choisit la meilleure réponse, etc.).
class CommunityMockDataSource implements CommunityRemoteDataSource {
  CommunityMockDataSource({MockStore? store, this.latency = _defaultLatency})
      : _store = store ?? MockStore.instance;

  static const _defaultLatency = Duration(milliseconds: 280);

  final MockStore _store;

  /// Délai simulé du réseau (nul dans les tests).
  final Duration latency;

  MockCommunity get _db => _store.community;

  Future<void> _wait() => Future<void>.delayed(latency);

  /// Pseudo du membre connecté. Après un redémarrage le magasin ne connaît
  /// plus la session : on retombe sur le compte de démonstration.
  String get _me {
    final user = _store.currentUser;
    final pseudo = user?.pseudo?.trim() ?? '';
    if (pseudo.isNotEmpty) return pseudo;
    return (user?.canEndorse ?? false)
        ? MockCommunity.teacherPseudo
        : MockCommunity.studentPseudo;
  }

  Author _author(String pseudo) {
    final known = _db.members[pseudo];
    if (known != null) return known;
    final user = _store.currentUser;
    final created = Author(
      pseudo: pseudo,
      filiere: pseudo == _me ? user?.filiere : null,
      level: pseudo == _me ? user?.level : null,
      isTeacher: pseudo == _me && (user?.isTeacher ?? false),
    );
    _db.members[pseudo] = created;
    return created;
  }

  // --- Conversion du magasin vers les entités, vues par le membre connecté ---

  static String _excerpt(String body) {
    final text = body.trim();
    return text.length <= 280 ? text : '${text.substring(0, 280).trimRight()}…';
  }

  /// Ceux qui ont voté « Utile », les plus récents d'abord.
  static List<String> _likersOf(Map<String, int> votes) => [
        for (final entry in votes.entries.toList().reversed)
          if (entry.value == 1) entry.key,
      ];

  Answer _answer(MockAnswer a, {bool full = true}) {
    final likers = _likersOf(a.votes);
    return Answer(
      xId: a.xId,
      excerpt: _excerpt(a.body),
      body: full ? a.body : '',
      imageUrl: a.imageUrl,
      score: a.score,
      isAccepted: a.isAccepted,
      teacherEndorsed: a.teacherEndorsed,
      thanksCount: a.thanks.length,
      commentCount: a.comments.length,
      createdAt: a.createdAt,
      author: _author(a.author),
      likers: likers.take(3).toList(),
      likeCount: likers.length,
      myVote: a.votes[_me] ?? 0,
      myThanks: a.thanks.contains(_me),
      isMine: a.author == _me,
      edited: full && a.edited,
    );
  }

  /// Acceptée d'abord, puis validée par un professeur, puis par score.
  static List<MockAnswer> _ranked(List<MockAnswer> answers) {
    int rank(MockAnswer a) => a.isAccepted ? 0 : (a.teacherEndorsed ? 1 : 2);
    return [...answers]..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return a.createdAt.compareTo(b.createdAt);
      });
  }

  Question _question(MockQuestion q, {required bool full}) {
    final likers = _likersOf(q.votes);
    final ranked = _ranked(q.answers);
    return Question(
      xId: q.xId,
      title: q.title,
      excerpt: _excerpt(q.body),
      body: full ? q.body : '',
      filiere: q.filiere,
      subject: q.subject,
      tags: [...q.tags],
      imageUrl: q.imageUrl,
      score: q.score,
      answerCount: q.answers.length,
      viewCount: q.viewCount,
      shareCount: q.shareCount,
      commentCount: q.comments.length,
      hasAccepted: q.answers.any((a) => a.isAccepted),
      createdAt: q.createdAt,
      author: _author(q.author),
      likers: likers.take(3).toList(),
      likeCount: likers.length,
      myVote: q.votes[_me] ?? 0,
      isMine: q.author == _me,
      topAnswer: ranked.isEmpty ? null : _answer(ranked.first, full: false),
      edited: full && q.edited,
      answers: full ? [for (final a in ranked) _answer(a)] : const [],
    );
  }

  PostComment _comment(MockComment c) => PostComment(
        xId: c.xId,
        body: c.body,
        createdAt: c.createdAt,
        author: _author(c.author),
        isMine: c.author == _me,
      );

  // --- Recherche dans le magasin ---

  static const _notFound =
      ServerException(message: 'Contenu introuvable.', statusCode: 404);

  MockQuestion _findQuestion(String xId) => _db.questions.firstWhere(
        (q) => q.xId == xId,
        orElse: () => throw const ServerException(
          message: 'Question introuvable.',
          statusCode: 404,
        ),
      );

  (MockQuestion, MockAnswer) _findAnswer(String xId) {
    for (final q in _db.questions) {
      for (final a in q.answers) {
        if (a.xId == xId) return (q, a);
      }
    }
    throw const ServerException(
      message: 'Réponse introuvable.',
      statusCode: 404,
    );
  }

  /// Votes, auteur et commentaires de la publication visée.
  ({Map<String, int> votes, String author, List<MockComment> comments})
      _post(PostType type, String xId) {
    if (type == PostType.question) {
      final q = _findQuestion(xId);
      return (votes: q.votes, author: q.author, comments: q.comments);
    }
    final (_, a) = _findAnswer(xId);
    return (votes: a.votes, author: a.author, comments: a.comments);
  }

  static bool _sameFiliere(String a, String b) =>
      AppConstants.canonicalFiliere(a).toLowerCase() ==
      AppConstants.canonicalFiliere(b).toLowerCase();

  /// Nombre de mots de [search] (3 lettres au moins) présents dans la question.
  static int _matches(MockQuestion q, String search) {
    final haystack =
        '${q.title} ${q.body} ${q.tags.join(' ')} ${q.subject ?? ''}'
            .toLowerCase();
    final words = search
        .toLowerCase()
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((w) => w.length >= 3)
        .toSet();
    if (words.isEmpty) return haystack.contains(search.toLowerCase()) ? 1 : 0;
    return words.where(haystack.contains).length;
  }

  // --- Contrat ---

  @override
  Future<CommunityMeta> getMeta() async {
    await _wait();
    final filieres = <String>{};
    final subjects = <String>{};
    final tags = <String, int>{};
    var answers = 0;
    for (final q in _db.questions) {
      filieres.add(q.filiere);
      if (q.subject != null) subjects.add(q.subject!);
      for (final tag in q.tags) {
        tags[tag] = (tags[tag] ?? 0) + 1;
      }
      answers += q.answers.length;
    }
    final tagCounts = [
      for (final entry in tags.entries) TagCount(entry.key, entry.value),
    ]..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.name.compareTo(b.name);
      });
    return CommunityMeta(
      filieres: filieres.toList()..sort(),
      subjects: subjects.toList()..sort(),
      tags: tagCounts.take(20).toList(),
      questionCount: _db.questions.length,
      answerCount: answers,
      memberCount: _db.members.length,
    );
  }

  @override
  Future<Paged<Question>> getQuestions(QuestionQuery query) async {
    await _wait();
    final search = query.search?.trim() ?? '';
    final filiere = query.filiere?.trim() ?? '';
    final subject = query.subject?.trim() ?? '';
    final tag = query.tag?.trim().toLowerCase() ?? '';

    final found = _db.questions.where((q) {
      if (filiere.isNotEmpty && !_sameFiliere(q.filiere, filiere)) return false;
      if (subject.isNotEmpty &&
          (q.subject ?? '').toLowerCase() != subject.toLowerCase()) {
        return false;
      }
      if (tag.isNotEmpty && !q.tags.contains(tag)) return false;
      if (search.isNotEmpty && _matches(q, search) == 0) return false;
      if (query.sort == QuestionSort.unanswered && q.answers.isNotEmpty) {
        return false;
      }
      return true;
    }).toList();

    int byDate(MockQuestion a, MockQuestion b) =>
        b.createdAt.compareTo(a.createdAt);
    switch (query.sort) {
      case QuestionSort.recent:
      case QuestionSort.unanswered:
        found.sort(byDate);
      case QuestionSort.votes:
        found.sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          return byScore != 0 ? byScore : byDate(a, b);
        });
      case QuestionSort.active:
        found.sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    }

    final size = query.size.clamp(1, 50);
    final page = query.page < 1 ? 1 : query.page;
    final totalPages = found.isEmpty ? 1 : ((found.length - 1) ~/ size) + 1;
    final items = found.skip((page - 1) * size).take(size);
    return Paged<Question>(
      items: [for (final q in items) _question(q, full: false)],
      total: found.length,
      page: page,
      size: size,
      totalPages: totalPages,
    );
  }

  @override
  Future<Question> getQuestion(String xId) async {
    await _wait();
    final q = _findQuestion(xId);
    q.viewCount++;
    return _question(q, full: true);
  }

  @override
  Future<String> askQuestion(QuestionDraft draft) async {
    await _wait();
    final question = MockQuestion(
      xId: _db.nextXId('q'),
      author: _me,
      title: draft.title.trim(),
      body: draft.body.trim(),
      filiere: draft.filiere.trim(),
      subject: _clean(draft.subject),
      tags: [...draft.tags],
      imageUrl: draft.imageUrl,
      createdAt: DateTime.now(),
    );
    _author(_me);
    _db.questions.add(question);
    return question.xId;
  }

  static String? _clean(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  @override
  Future<void> updateQuestion(String xId, QuestionDraft draft) async {
    await _wait();
    final q = _findQuestion(xId);
    if (q.author != _me) {
      throw const ServerException(
        message: 'Seul l’auteur peut modifier cette question.',
        statusCode: 403,
      );
    }
    q
      ..title = draft.title.trim()
      ..body = draft.body.trim()
      ..filiere = draft.filiere.trim()
      ..subject = _clean(draft.subject)
      ..tags = [...draft.tags]
      ..imageUrl = draft.imageUrl
      ..edited = true;
  }

  @override
  Future<void> deleteQuestion(String xId) async {
    await _wait();
    final q = _findQuestion(xId);
    if (q.author != _me) {
      throw const ServerException(
        message: 'Seul l’auteur peut supprimer cette question.',
        statusCode: 403,
      );
    }
    if (q.answers.isNotEmpty) {
      throw const ServerException(
        message: 'Cette question a déjà des réponses : elle ne peut plus '
            'être supprimée.',
        statusCode: 403,
      );
    }
    _db.questions.remove(q);
  }

  @override
  Future<String> postAnswer({
    required String questionXId,
    required String body,
    String? imageUrl,
  }) async {
    await _wait();
    final q = _findQuestion(questionXId);
    final answer = MockAnswer(
      xId: _db.nextXId('a'),
      author: _me,
      body: body.trim(),
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );
    _author(_me);
    q.answers.add(answer);
    return answer.xId;
  }

  @override
  Future<void> updateAnswer({
    required String xId,
    required String body,
    String? imageUrl,
  }) async {
    await _wait();
    final (_, a) = _findAnswer(xId);
    if (a.author != _me) {
      throw const ServerException(
        message: 'Seul l’auteur peut modifier cette réponse.',
        statusCode: 403,
      );
    }
    a
      ..body = body.trim()
      ..imageUrl = imageUrl
      ..edited = true;
  }

  @override
  Future<void> deleteAnswer(String xId) async {
    await _wait();
    final (q, a) = _findAnswer(xId);
    if (a.author != _me) {
      throw const ServerException(
        message: 'Seul l’auteur peut supprimer cette réponse.',
        statusCode: 403,
      );
    }
    q.answers.remove(a);
  }

  @override
  Future<void> toggleAccept({
    required String questionXId,
    required String answerXId,
  }) async {
    await _wait();
    final q = _findQuestion(questionXId);
    if (q.author != _me) {
      throw const ServerException(
        message: 'Seul l’auteur de la question choisit la meilleure réponse.',
        statusCode: 403,
      );
    }
    final target = q.answers.firstWhere(
      (a) => a.xId == answerXId,
      orElse: () => throw _notFound,
    );
    final accept = !target.isAccepted;
    for (final a in q.answers) {
      a.isAccepted = false;
    }
    target.isAccepted = accept;
  }

  @override
  Future<int> shareQuestion(String xId) async {
    await _wait();
    return ++_findQuestion(xId).shareCount;
  }

  @override
  Future<ThanksResult> toggleThanks(String answerXId) async {
    await _wait();
    final (_, a) = _findAnswer(answerXId);
    if (a.author == _me) {
      throw const ServerException(
        message: 'C’est votre réponse.',
        statusCode: 403,
      );
    }
    final thanked = !a.thanks.remove(_me);
    if (thanked) a.thanks.add(_me);
    return ThanksResult(thanksCount: a.thanks.length, thanked: thanked);
  }

  @override
  Future<bool> toggleEndorse(String answerXId) async {
    await _wait();
    if (!(_store.currentUser?.canEndorse ?? false)) {
      throw const ServerException(
        message: 'Réservé aux professeurs vérifiés.',
        statusCode: 403,
      );
    }
    final (_, a) = _findAnswer(answerXId);
    a.teacherEndorsed = !a.teacherEndorsed;
    return a.teacherEndorsed;
  }

  @override
  Future<VoteResult> vote({
    required PostType type,
    required String xId,
    required int value,
  }) async {
    await _wait();
    final post = _post(type, xId);
    if (post.author == _me) {
      throw const ServerException(
        message: 'Vous ne pouvez pas voter pour votre propre contenu.',
        statusCode: 403,
      );
    }
    // Retiré puis remis : le vote le plus récent passe en fin de liste.
    post.votes.remove(_me);
    if (value != 0) post.votes[_me] = value > 0 ? 1 : -1;
    final score = post.votes.values.fold(0, (sum, v) => sum + v);
    return VoteResult(score: score, myVote: post.votes[_me] ?? 0);
  }

  @override
  Future<LikersList> getLikers(PostType type, String xId) async {
    await _wait();
    final likers = _likersOf(_post(type, xId).votes);
    return LikersList(
      total: likers.length,
      items: [for (final pseudo in likers) _author(pseudo)],
    );
  }

  @override
  Future<List<PostComment>> getComments(PostType type, String xId) async {
    await _wait();
    return [for (final c in _post(type, xId).comments) _comment(c)];
  }

  @override
  Future<CommentPosted> postComment({
    required PostType type,
    required String xId,
    required String body,
  }) async {
    await _wait();
    final comments = _post(type, xId).comments;
    final comment = MockComment(
      xId: _db.nextXId('c'),
      author: _me,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    _author(_me);
    comments.add(comment);
    return CommentPosted(
      comment: _comment(comment),
      commentCount: comments.length,
    );
  }

  @override
  Future<int> deleteComment(String xId) async {
    await _wait();
    final threads = [
      for (final q in _db.questions) ...[
        q.comments,
        for (final a in q.answers) a.comments,
      ],
    ];
    for (final comments in threads) {
      final index = comments.indexWhere((c) => c.xId == xId);
      if (index < 0) continue;
      if (comments[index].author != _me) {
        throw const ServerException(
          message: 'Seul l’auteur peut supprimer ce commentaire.',
          statusCode: 403,
        );
      }
      comments.removeAt(index);
      return comments.length;
    }
    throw const ServerException(
      message: 'Commentaire introuvable.',
      statusCode: 404,
    );
  }

  /// Aucun envoi en mode simulé : la photo reste sur l'appareil et son
  /// chemin local sert d'adresse (voir `PostImage`).
  @override
  Future<String> uploadImage(String filePath) async {
    await _wait();
    return filePath;
  }

  @override
  Future<bool> report({
    required ReportTarget target,
    required String xId,
    required ReportReason reason,
    String? details,
  }) async {
    await _wait();
    // Un seul signalement ne masque pas le contenu.
    return false;
  }
}
