import 'package:flutter_test/flutter_test.dart';
import 'package:stoudent/features/community/domain/entities/likes.dart';

void main() {
  group('Phrase « qui a aimé »', () {
    test('Toi, un pseudo et les autres', () {
      const likes = Likes(
        score: 14,
        myVote: 1,
        likers: ['Awa', 'Yao'],
        likeCount: 14,
      );
      expect(
        likes.sentence(me: 'Awa'),
        'Toi, Yao et 12 autres trouvent ça utile',
      );
    });

    test('un seul autre : singulier', () {
      const likes = Likes(
        score: 4,
        myVote: 0,
        likers: ['Yao', 'Serge', 'Eric'],
        likeCount: 4,
      );
      expect(
        likes.sentence(me: 'Awa'),
        'Yao, Serge, Eric et 1 autre trouvent ça utile',
      );
    });

    test('tous nommés : « et » avant le dernier', () {
      const likes = Likes(
        score: 3,
        myVote: 1,
        likers: ['Awa', 'Yao', 'Serge'],
        likeCount: 3,
      );
      expect(likes.sentence(me: 'Awa'), 'Toi, Yao et Serge trouvent ça utile');
    });

    test('accord du verbe avec un seul 👍', () {
      const mine = Likes(score: 1, myVote: 1, likers: ['Awa'], likeCount: 1);
      const other = Likes(score: 1, myVote: 0, likers: ['Yao'], likeCount: 1);
      expect(mine.sentence(me: 'Awa'), 'Toi trouves ça utile');
      expect(other.sentence(me: 'Awa'), 'Yao trouve ça utile');
    });

    test('aucun 👍 : pas de phrase ; pseudos absents : nombre de membres', () {
      const none = Likes(score: -1, myVote: 0, likers: [], likeCount: 0);
      const anonymous = Likes(score: 3, myVote: 0, likers: [], likeCount: 3);
      expect(none.sentence(me: 'Awa'), isNull);
      expect(anonymous.sentence(), '3 membres trouvent ça utile');
    });
  });

  group('Bascule du vote', () {
    test('réappuyer sur son choix le retire', () {
      expect(nextVoteValue(current: 0, direction: 1), 1);
      expect(nextVoteValue(current: 1, direction: 1), 0);
      expect(nextVoteValue(current: -1, direction: -1), 0);
      expect(nextVoteValue(current: 1, direction: -1), -1);
      expect(nextVoteValue(current: -1, direction: 1), 1);
    });

    test('après un 👍, le membre passe en tête de liste (3 au plus)', () {
      const before = Likes(
        score: 5,
        myVote: 0,
        likers: ['Yao', 'Serge', 'Eric'],
        likeCount: 5,
      );
      final after = before.afterVote(score: 6, myVote: 1, me: 'Awa');
      expect(after.likers, ['Awa', 'Yao', 'Serge']);
      expect(after.likeCount, 6);
      expect(after.score, 6);
      expect(after.sentence(me: 'Awa'), 'Toi, Yao, Serge et 3 autres trouvent ça utile');
    });

    test('retirer son 👍 le sort de la liste', () {
      const before = Likes(
        score: 2,
        myVote: 1,
        likers: ['Awa', 'Yao'],
        likeCount: 2,
      );
      final after = before.afterVote(score: 1, myVote: 0, me: 'Awa');
      expect(after.likers, ['Yao']);
      expect(after.likeCount, 1);
      expect(after.myVote, 0);
    });

    test('passer de 👍 à « pas utile » retire le 👍 sans descendre sous zéro', () {
      const before = Likes(score: 1, myVote: 1, likers: ['Awa'], likeCount: 1);
      final after = before.afterVote(score: -1, myVote: -1, me: 'Awa');
      expect(after.likers, isEmpty);
      expect(after.likeCount, 0);
      expect(after.sentence(me: 'Awa'), isNull);

      const odd = Likes(score: 0, myVote: 1, likers: [], likeCount: 0);
      expect(odd.afterVote(score: 0, myVote: 0, me: 'Awa').likeCount, 0);
    });
  });
}
