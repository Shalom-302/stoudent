import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/core/error/failures.dart';
import 'package:stoudent/features/auth/domain/entities/auth_user.dart';
import 'package:stoudent/features/community/data/datasources/community_mock_datasource.dart';
import 'package:stoudent/features/community/data/repositories/community_repository_impl.dart';
import 'package:stoudent/features/community/domain/entities/community_enums.dart';
import 'package:stoudent/features/community/domain/entities/community_misc.dart';
import 'package:stoudent/features/community/domain/entities/question.dart';
import 'package:stoudent/features/community/domain/entities/question_draft.dart';
import 'package:stoudent/features/community/domain/usecases/answer_usecases.dart';
import 'package:stoudent/features/community/domain/usecases/question_usecases.dart';
import 'package:stoudent/features/community/domain/usecases/social_usecases.dart';
import 'package:stoudent/shared/mock/mock_community.dart';
import 'package:stoudent/shared/mock/mock_store.dart';

/// Parcours de démonstration hors ligne : les règles du serveur rejouées par
/// la datasource simulée, à travers le dépôt et les cas d'usage.
void main() {
  const awa = AuthUser(
    id: 1,
    phone: '2250700000001',
    pseudo: 'Awa',
    filiere: 'RIT',
    level: 'BTS 2',
  );
  const teacher = AuthUser(
    id: 2,
    phone: '2250700000002',
    pseudo: MockCommunity.teacherPseudo,
    roles: ['teacher'],
  );

  late CommunityRepositoryImpl repository;

  T ok<T>(dynamic either) => (either as dynamic).getOrElse(
        (Failure f) => throw StateError('Échec inattendu : ${f.message}'),
      ) as T;

  Future<List<Question>> feed([QuestionQuery query = const QuestionQuery()]) async =>
      ok<Paged<Question>>(await repository.getQuestions(query)).items;

  setUp(() {
    MockStore.instance
      ..community = MockCommunity()
      ..currentUser = awa;
    repository = CommunityRepositoryImpl(
      CommunityMockDataSource(latency: Duration.zero),
    );
  });

  test('le jeu de démonstration couvre le contrat', () async {
    final questions = await feed(const QuestionQuery(size: 50));
    expect(questions.length, greaterThanOrEqualTo(8));
    expect(
      questions.map((q) => q.filiere).toSet(),
      containsAll(['IDA', 'RIT', 'FCGE', 'GEC', 'ELT']),
    );
    expect(questions.any((q) => q.imageUrl != null), isTrue);
    expect(questions.any((q) => q.answerCount == 0), isTrue);
    expect(questions.any((q) => q.hasAccepted), isTrue);
    expect(questions.any((q) => q.topAnswer?.teacherEndorsed ?? false), isTrue);
    expect(questions.any((q) => q.isMine), isTrue);
    for (final q in questions.where((q) => q.answerCount > 0)) {
      expect(q.answerCount, inInclusiveRange(2, 3));
    }

    final shannon = questions.firstWhere((q) => q.title.contains('Shannon'));
    final detail = ok<Question>(await repository.getQuestion(shannon.xId));
    expect(detail.body, contains(r'$f_e > 2 f_{max}$'));
    expect(detail.body, contains('```python'));
    expect(
      detail.likes.sentence(me: 'Awa'),
      'Toi, Oumar, Patrick et 11 autres trouvent ça utile',
    );

    final meta = ok<CommunityMeta>(await repository.getMeta());
    expect(meta.questionCount, questions.length);
    expect(meta.subjects, contains('Réseaux'));
  });

  test('tri, filtres, recherche et pagination', () async {
    final unanswered =
        await feed(const QuestionQuery(sort: QuestionSort.unanswered));
    expect(unanswered, isNotEmpty);
    expect(unanswered.every((q) => q.answerCount == 0), isTrue);

    final byVotes = await feed(const QuestionQuery(sort: QuestionSort.votes));
    for (var i = 1; i < byVotes.length; i++) {
      expect(byVotes[i - 1].score, greaterThanOrEqualTo(byVotes[i].score));
    }

    final rit = await feed(const QuestionQuery(filiere: 'rit'));
    expect(rit, isNotEmpty);
    expect(rit.every((q) => q.filiere == 'RIT'), isTrue);

    final tagged = await feed(const QuestionQuery(tag: 'merise'));
    expect(tagged.single.title, contains('MCD'));

    final found = await feed(const QuestionQuery(search: 'association MCD'));
    expect(found.first.title, contains('MCD'));
    expect(await feed(const QuestionQuery(search: 'zzzzzz')), isEmpty);

    final page1 = ok<Paged<Question>>(
      await repository.getQuestions(const QuestionQuery(size: 4)),
    );
    final page2 = ok<Paged<Question>>(
      await repository.getQuestions(const QuestionQuery(size: 4, page: 2)),
    );
    expect(page1.items, hasLength(4));
    expect(page1.hasMore, isTrue);
    expect(page1.totalPages, (page1.total / 4).ceil());
    expect(
      page1.items.map((q) => q.xId).toSet().intersection(
            page2.items.map((q) => q.xId).toSet(),
          ),
      isEmpty,
    );
  });

  test('voter : 👍 puis 👍 retire le vote ; jamais pour son propre contenu', () async {
    final vote = CastVoteUseCase(repository);
    final questions = await feed();
    final other = questions.firstWhere((q) => !q.isMine && q.myVote == 0);

    final liked = ok<VoteResult>(
      await vote(
        (type: PostType.question, xId: other.xId, currentVote: 0, direction: 1),
      ),
    );
    expect(liked.myVote, 1);
    expect(liked.score, other.score + 1);
    final after = (await feed()).firstWhere((q) => q.xId == other.xId);
    expect(after.likers.first, 'Awa');
    expect(after.likeCount, other.likeCount + 1);

    final removed = ok<VoteResult>(
      await vote(
        (type: PostType.question, xId: other.xId, currentVote: 1, direction: 1),
      ),
    );
    expect(removed.myVote, 0);
    expect(removed.score, other.score);

    final mine = questions.firstWhere((q) => q.isMine);
    final refused = await vote(
      (type: PostType.question, xId: mine.xId, currentVote: 0, direction: 1),
    );
    expect(refused.isLeft(), isTrue);
  });

  test('merci : bascule, refusé sur sa propre réponse', () async {
    final thanks = ToggleThanksUseCase(repository);
    final shannon = (await feed()).firstWhere((q) => q.title.contains('Shannon'));
    final detail = ok<Question>(await repository.getQuestion(shannon.xId));
    final other = detail.answers.firstWhere((a) => !a.isMine);
    final own = detail.answers.firstWhere((a) => a.isMine);

    final given = ok<ThanksResult>(await thanks(other.xId));
    expect(given.thanked, isTrue);
    expect(given.thanksCount, other.thanksCount + 1);
    final withdrawn = ok<ThanksResult>(await thanks(other.xId));
    expect(withdrawn.thanked, isFalse);
    expect(withdrawn.thanksCount, other.thanksCount);

    expect((await thanks(own.xId)).isLeft(), isTrue);
  });

  test('meilleure réponse : l’auteur de la question seulement, une seule à la fois', () async {
    final accept = ToggleAcceptAnswerUseCase(repository);
    final mine = (await feed()).firstWhere((q) => q.isMine && q.answerCount > 1);
    var detail = ok<Question>(await repository.getQuestion(mine.xId));
    final first = detail.answers[0].xId;
    final second = detail.answers[1].xId;

    await accept((questionXId: mine.xId, answerXId: first));
    await accept((questionXId: mine.xId, answerXId: second));
    detail = ok<Question>(await repository.getQuestion(mine.xId));
    expect(detail.answers.where((a) => a.isAccepted).map((a) => a.xId), [second]);
    // La réponse acceptée passe en premier.
    expect(detail.answers.first.xId, second);
    expect(detail.hasAccepted, isTrue);

    await accept((questionXId: mine.xId, answerXId: second));
    detail = ok<Question>(await repository.getQuestion(mine.xId));
    expect(detail.answers.any((a) => a.isAccepted), isFalse);

    final notMine = (await feed()).firstWhere((q) => !q.isMine && q.answerCount > 0);
    final refused = await accept(
      (questionXId: notMine.xId, answerXId: notMine.topAnswer!.xId),
    );
    expect(refused.isLeft(), isTrue);
  });

  test('validation : réservée aux professeurs, bascule', () async {
    final endorse = ToggleEndorseUseCase(repository);
    final java = (await feed()).firstWhere((q) => q.title.contains('Java'));
    final answer = java.topAnswer!;
    expect(answer.teacherEndorsed, isFalse);

    expect((await endorse(answer.xId)).isLeft(), isTrue);

    MockStore.instance.currentUser = teacher;
    expect(ok<bool>(await endorse(answer.xId)), isTrue);
    expect(ok<bool>(await endorse(answer.xId)), isFalse);
  });

  test('poser, modifier, répondre, puis suppression refusée dès qu’il y a une réponse', () async {
    final ask = AskQuestionUseCase(repository);
    const draft = QuestionDraft(
      title: 'Comment configurer un VLAN sur un switch ?',
      body: 'Je dois séparer deux services sur le même switch.',
      filiere: 'RIT',
      tags: ['vlan'],
    );
    expect((await ask(const QuestionDraft(title: 'Court', body: 'x', filiere: 'RIT'))).isLeft(), isTrue);

    final xId = ok<String>(await ask(draft));
    expect(xId.length, inInclusiveRange(8, 32));
    expect((await feed()).first.xId, xId);

    await UpdateQuestionUseCase(repository)(
      (
        xId: xId,
        draft: const QuestionDraft(
          title: 'Comment configurer deux VLAN sur un switch ?',
          body: 'Je dois séparer deux services sur le même switch.',
          filiere: 'RIT',
        ),
      ),
    );
    var detail = ok<Question>(await repository.getQuestion(xId));
    expect(detail.title, contains('deux VLAN'));
    expect(detail.edited, isTrue);
    expect(detail.tags, isEmpty);
    expect(detail.canDelete, isTrue);

    // Un autre membre répond.
    MockStore.instance.currentUser = teacher;
    final answerXId = ok<String>(
      await PostAnswerUseCase(repository)(
        (
          questionXId: xId,
          body: 'Crée les VLAN 10 et 20 puis affecte les ports.',
          imageUrl: null,
        ),
      ),
    );
    expect(
      (await PostAnswerUseCase(repository)(
        (questionXId: xId, body: 'Trop court', imageUrl: null),
      ))
          .isLeft(),
      isTrue,
    );

    MockStore.instance.currentUser = awa;
    detail = ok<Question>(await repository.getQuestion(xId));
    expect(detail.answers.single.xId, answerXId);
    expect(detail.canDelete, isFalse);
    expect((await repository.deleteQuestion(xId)).isLeft(), isTrue);
    // Awa ne peut ni modifier ni supprimer la réponse d'un autre.
    expect((await repository.deleteAnswer(answerXId)).isLeft(), isTrue);

    MockStore.instance.currentUser = teacher;
    expect((await repository.deleteAnswer(answerXId)).isRight(), isTrue);
    MockStore.instance.currentUser = awa;
    expect((await repository.deleteQuestion(xId)).isRight(), isTrue);
    expect((await feed()).any((q) => q.xId == xId), isFalse);
  });

  test('commentaires : ajout, compteur, suppression par l’auteur seulement', () async {
    final question = (await feed()).firstWhere((q) => !q.isMine);
    final posted = ok<CommentPosted>(
      await PostCommentUseCase(repository)(
        (type: PostType.question, xId: question.xId, body: '  Bonne question !  '),
      ),
    );
    expect(posted.comment.body, 'Bonne question !');
    expect(posted.comment.isMine, isTrue);
    expect(posted.commentCount, question.commentCount + 1);
    expect(
      (await PostCommentUseCase(repository)(
        (type: PostType.question, xId: question.xId, body: ' a '),
      ))
          .isLeft(),
      isTrue,
    );

    MockStore.instance.currentUser = teacher;
    expect((await repository.deleteComment(posted.comment.xId)).isLeft(), isTrue);
    MockStore.instance.currentUser = awa;
    expect(
      ok<int>(await repository.deleteComment(posted.comment.xId)),
      question.commentCount,
    );
  });

  test('partage compté, « qui a aimé » complet, vue comptée', () async {
    final question = (await feed()).firstWhere((q) => q.title.contains('Shannon'));
    expect(
      ok<int>(await ShareQuestionUseCase(repository)(question.xId)),
      question.shareCount + 1,
    );
    final likers = ok<LikersList>(
      await repository.getLikers(PostType.question, question.xId),
    );
    expect(likers.total, question.likeCount);
    expect(likers.items.first.pseudo, 'Awa');

    final first = ok<Question>(await repository.getQuestion(question.xId));
    final second = ok<Question>(await repository.getQuestion(question.xId));
    expect(second.viewCount, first.viewCount + 1);
  });
}
