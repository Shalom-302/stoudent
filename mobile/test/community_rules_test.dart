import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/core/constants/app_constants.dart';
import 'package:stoudent/core/utils/time_ago.dart';
import 'package:stoudent/features/community/data/models/community_models.dart';
import 'package:stoudent/features/community/domain/entities/community_enums.dart';
import 'package:stoudent/features/community/domain/entities/question_draft.dart';
import 'package:stoudent/features/community/domain/usecases/answer_usecases.dart';
import 'package:stoudent/features/community/domain/usecases/question_usecases.dart';
import 'package:stoudent/features/community/domain/usecases/social_usecases.dart';

void main() {
  group('Formulaire de question', () {
    test('tags : virgules ou espaces, sans #, minuscules, sans doublon', () {
      expect(
        QuestionDraft.parseTags('merise, #MCD  sql,merise ,, '),
        ['merise', 'mcd', 'sql'],
      );
      expect(QuestionDraft.parseTags('   '), isEmpty);
    });

    QuestionDraft draft({
      String title = 'Comment passer du MCD au MLD ?',
      String body = 'Voici le détail de ma question, assez long.',
      String filiere = 'IDA',
      List<String> tags = const [],
    }) =>
        QuestionDraft(title: title, body: body, filiere: filiere, tags: tags);

    test('bornes du serveur', () {
      expect(draft().problem, isNull);
      expect(draft(title: 'Trop court').problem, isNull);
      expect(draft(title: 'Court ?').problem, contains('au moins 10'));
      expect(draft(body: 'Trop bref.').problem, contains('20 caractères'));
      expect(draft(filiere: ' ').problem, 'Choisis une filière.');
      expect(
        draft(tags: ['a', 'b', 'c', 'd', 'e', 'f']).problem,
        '5 tags maximum.',
      );
      expect(draft(tags: ['a', 'b', 'c', 'd', 'e']).problem, isNull);
      expect(draft(tags: ['x' * 41]).problem, contains('Tag trop long'));
    });

    test('le corps envoyé porte toujours image_url (null retire la photo)', () {
      final json = QuestionModel.draftToJson(
        const QuestionDraft(
          title: '  Comment passer du MCD au MLD ?  ',
          body: ' Voici le détail de ma question. ',
          filiere: ' IDA ',
          subject: '  ',
          tags: ['merise'],
        ),
      );
      expect(json, {
        'title': 'Comment passer du MCD au MLD ?',
        'body': 'Voici le détail de ma question.',
        'filiere': 'IDA',
        'subject': null,
        'tags': ['merise'],
        'image_url': null,
      });
    });
  });

  test('réponse : 20 caractères au moins', () {
    expect(answerBodyProblem('  Trop court.  '), isNotNull);
    expect(answerBodyProblem('x' * 19), isNotNull);
    expect(answerBodyProblem('x' * 20), isNull);
    expect(answerBodyProblem('x' * 20001), isNotNull);
  });

  test('commentaire : 2 à 600 caractères', () {
    expect(commentProblem(' a '), isNotNull);
    expect(commentProblem('ok'), isNull);
    expect(commentProblem('x' * 600), isNull);
    expect(commentProblem('x' * 601), isNotNull);
  });

  test('signalement : « lien cassé » et « je suis l’auteur » pour un document seulement', () {
    for (final target in [
      ReportTarget.question,
      ReportTarget.answer,
      ReportTarget.comment,
    ]) {
      final reasons = ReportReason.offeredFor(target);
      expect(reasons, isNot(contains(ReportReason.brokenLink)));
      expect(reasons, isNot(contains(ReportReason.copyright)));
      expect(reasons, hasLength(5));
    }
    expect(
      ReportReason.offeredFor(ReportTarget.resource),
      ReportReason.values,
    );
    expect(ReportReason.fromApi('off_topic'), ReportReason.offTopic);
  });

  test('partage WhatsApp : titre, invitation et lien du site', () {
    const title = 'Shannon : quelle fréquence & pourquoi ?';
    final text = questionShareText(title: title, xId: 'abcd1234');
    expect(
      text,
      'Shannon : quelle fréquence & pourquoi ? — réponds sur STOODENT : '
      '${AppConstants.siteUrl}/questions/abcd1234',
    );
    final uri = questionShareUri(title: title, xId: 'abcd1234');
    expect(uri.host, 'wa.me');
    // Le « & » du titre est encodé : il ne coupe pas le paramètre.
    expect(uri.queryParameters.keys, ['text']);
    expect(uri.queryParameters['text'], text);
  });

  test('temps écoulé, mêmes paliers que le site', () {
    final now = DateTime(2026, 6, 15, 12);
    String ago(Duration d) => timeAgo(now.subtract(d), now: now);
    expect(ago(const Duration(seconds: 40)), 'à l’instant');
    expect(ago(const Duration(minutes: 1)), 'il y a 1 minute');
    expect(ago(const Duration(minutes: 35)), 'il y a 35 minutes');
    expect(ago(const Duration(hours: 5)), 'il y a 5 heures');
    expect(ago(const Duration(days: 1)), 'hier');
    expect(ago(const Duration(days: 2)), 'avant-hier');
    expect(ago(const Duration(days: 4)), 'il y a 4 jours');
    expect(ago(const Duration(days: 8)), 'la semaine dernière');
    expect(ago(const Duration(days: 21)), 'il y a 3 semaines');
    expect(ago(const Duration(days: 40)), 'le mois dernier');
    expect(ago(const Duration(days: 800)), 'il y a 2 ans');
  });

  test('lecture d’une question de l’API (champs du contrat)', () {
    final q = QuestionModel.fromJson({
      'x_id': 'q1234567',
      'title': 'Titre de la question',
      'excerpt': 'Extrait…',
      'filiere': 'RIT',
      'subject': null,
      'tags': ['reseau'],
      'image_url': '/api/v1/community/uploads/abc.jpg',
      'score': 3,
      'answer_count': 1,
      'view_count': 12,
      'share_count': 2,
      'comment_count': 4,
      'has_accepted': true,
      'created_time': '2026-01-15T14:30:00Z',
      'author': {
        'pseudo': 'Awa',
        'filiere': 'RIT',
        'level': 'BTS 2',
        'reputation': 85,
        'is_teacher': false,
      },
      'likers': ['Yao', 'Serge'],
      'like_count': 3,
      'my_vote': 1,
      'is_mine': false,
      'top_answer': {
        'x_id': 'a1234567',
        'excerpt': 'Début de la réponse',
        'score': 2,
        'is_accepted': true,
        'teacher_endorsed': true,
        'thanks_count': 1,
        'comment_count': 0,
        'created_time': '2026-01-15 15:00:00',
        'author': {'pseudo': 'Prof. Koné', 'reputation': 420, 'is_teacher': true},
        'likers': <String>[],
        'like_count': 0,
        'my_vote': 0,
        'my_thanks': true,
        'is_mine': false,
      },
    });
    expect(q.xId, 'q1234567');
    expect(q.subject, isNull);
    expect(q.imageUrl, '/api/v1/community/uploads/abc.jpg');
    expect(q.hasAccepted, isTrue);
    expect(q.createdAt.toUtc(), DateTime.utc(2026, 1, 15, 14, 30));
    expect(q.author.studyLine, 'RIT · BTS 2');
    expect(q.likes.sentence(me: 'Awa'), 'Yao, Serge et 1 autre trouvent ça utile');
    expect(q.topAnswer?.teacherEndorsed, isTrue);
    expect(q.topAnswer?.myThanks, isTrue);
    expect(q.topAnswer?.author.isTeacher, isTrue);
    expect(q.topAnswer?.createdAt.toUtc(), DateTime.utc(2026, 1, 15, 15));
    expect(q.answers, isEmpty);
    expect(q.canDelete, isFalse);
  });
}
