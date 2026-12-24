import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/domain/entities/community_enums.dart';
import '../../../community/domain/entities/community_misc.dart';
import '../../../community/domain/entities/question.dart';
import '../../../community/presentation/providers/community_providers.dart';

/// Nombre de questions sans réponse montrées sur l'accueil.
const int homeUnansweredCount = 3;

/// La filière du membre connecté, ou `null` si elle n'est pas renseignée.
final homeFiliereProvider = Provider<String?>((ref) {
  final filiere =
      ref.watch(authControllerProvider.select((s) => s.user?.filiere));
  final text = filiere?.trim() ?? '';
  return text.isEmpty ? null : text;
});

/// Le code de la filière du membre si c'est une filière du BTS (elle a alors
/// sa page dans la bibliothèque), sinon `null`.
String? libraryCodeOf(String? filiere) {
  if (filiere == null) return null;
  final code = AppConstants.canonicalFiliere(filiere).toUpperCase();
  for (final known in AppConstants.btsFilieres) {
    if (known.code.toUpperCase() == code) return known.code;
  }
  return null;
}

/// Les questions de la filière du membre qui attendent une réponse (toutes
/// filières si la sienne n'est pas renseignée), par le fil existant :
/// `GET /community/questions?filiere=…&sort=unanswered&size=3`.
final homeUnansweredProvider = FutureProvider<List<Question>>((ref) async {
  // Rechargé quand le compte change.
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  final filiere = ref.watch(homeFiliereProvider);
  final result = await ref.watch(getQuestionsUseCaseProvider)(
    QuestionQuery(
      filiere: filiere,
      sort: QuestionSort.unanswered,
      size: homeUnansweredCount,
    ),
  );
  return result.fold(
    (failure) => throw failure,
    (paged) => unansweredOnly(paged.items),
  );
});

/// Garde les questions sans réponse, [homeUnansweredCount] au plus.
List<Question> unansweredOnly(List<Question> questions) => questions
    .where((q) => q.answerCount == 0)
    .take(homeUnansweredCount)
    .toList();
