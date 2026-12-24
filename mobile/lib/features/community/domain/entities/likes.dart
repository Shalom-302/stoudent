import 'package:equatable/equatable.dart';

/// Valeur à envoyer quand on appuie sur 👍 ([direction] = 1) ou sur
/// « Pas utile » ([direction] = -1) : réappuyer sur son choix le retire (0).
int nextVoteValue({required int current, required int direction}) =>
    current == direction ? 0 : direction;

/// Score et « qui a aimé » d'une publication, tenus à jour après un vote du
/// membre sans recharger la page.
class Likes extends Equatable {
  const Likes({
    required this.score,
    required this.myVote,
    required this.likers,
    required this.likeCount,
  });

  /// Score net (👍 moins 👎).
  final int score;

  /// Vote du membre : -1, 0 ou 1.
  final int myVote;

  /// Trois pseudos au plus, les plus récents d'abord.
  final List<String> likers;

  /// Nombre total de 👍.
  final int likeCount;

  /// État après la réponse du serveur à un vote ([score], [myVote]).
  /// [me] est le pseudo du membre : il entre dans la liste ou en sort.
  Likes afterVote({required int score, required int myVote, String? me}) {
    final was = this.myVote == 1;
    final now = myVote == 1;
    var names = likers.where((name) => name != me).toList();
    if (now && me != null && me.isNotEmpty) {
      names = [me, ...names].take(3).toList();
    }
    final count = likeCount + (now ? 1 : 0) - (was ? 1 : 0);
    return Likes(
      score: score,
      myVote: myVote,
      likers: names,
      likeCount: count < 0 ? 0 : count,
    );
  }

  /// « Toi, Awa et 12 autres trouvent ça utile », ou `null` sans aucun 👍.
  String? sentence({String? me}) {
    if (likeCount <= 0) return null;
    final names = [for (final name in likers) name == me ? 'Toi' : name];
    final others = likeCount - names.length;

    String who;
    if (names.isEmpty) {
      who = '$likeCount membre${likeCount > 1 ? 's' : ''}';
    } else if (others > 0) {
      who = '${names.join(', ')} et $others autre${others > 1 ? 's' : ''}';
    } else if (names.length > 1) {
      who = '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
    } else {
      who = names.first;
    }

    final verb = likeCount > 1
        ? 'trouvent'
        : (names.isNotEmpty && names.first == 'Toi' ? 'trouves' : 'trouve');
    return '$who $verb ça utile';
  }

  @override
  List<Object?> get props => [score, myVote, likers, likeCount];
}
