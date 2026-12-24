import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/state_views.dart';
import '../controllers/feed_controller.dart';
import '../controllers/question_controller.dart';
import '../providers/community_providers.dart';
import '../widgets/community_ui.dart';
import '../widgets/question_form.dart';

/// Écran « Modifier la question » : le même formulaire, prérempli.
class EditQuestionScreen extends ConsumerWidget {
  const EditQuestionScreen({super.key, required this.xId});

  final String xId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final question = ref.watch(questionControllerProvider(xId));
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier la question')),
      body: SafeArea(
        child: question.when(
          loading: () => const LoadingSpinner(),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(questionControllerProvider(xId)),
          ),
          data: (q) {
            if (!q.isMine) {
              return const Center(
                child: EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'Modification impossible',
                  message: 'Seul l’auteur peut modifier cette question.',
                ),
              );
            }
            return QuestionForm(
              // Le formulaire ne se réinitialise pas quand la question est
              // rechargée en arrière-plan.
              key: ValueKey('edit-$xId'),
              initial: q,
              submitLabel: 'Enregistrer',
              pendingLabel: 'Enregistrement…',
              onSubmit: (draft) async {
                final result = await ref.read(updateQuestionUseCaseProvider)(
                  (xId: xId, draft: draft),
                );
                final failure = result.getLeft().toNullable();
                if (failure != null) return failure;
                await ref
                    .read(questionControllerProvider(xId).notifier)
                    .refresh();
                ref.invalidate(communityMetaProvider);
                await ref
                    .read(feedControllerProvider.notifier)
                    .refreshSilently();
                if (context.mounted) {
                  showCommunityMessage(context, 'Question modifiée.');
                  context.pop();
                }
                return null;
              },
            );
          },
        ),
      ),
    );
  }
}
