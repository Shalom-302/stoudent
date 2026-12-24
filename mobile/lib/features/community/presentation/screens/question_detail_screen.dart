import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/author_line.dart';
import '../../../../shared/widgets/rich_body.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/question.dart';
import '../controllers/feed_controller.dart';
import '../controllers/question_controller.dart';
import '../widgets/answer_composer.dart';
import '../widgets/answer_item.dart';
import '../widgets/community_ui.dart';
import '../widgets/post_image.dart';
import '../widgets/report_sheet.dart';
import '../widgets/social_controls.dart';

/// Page d'une question : le texte complet, ses réponses, et toutes les
/// actions (voter, remercier, commenter, répondre, choisir la meilleure
/// réponse, valider, modifier, supprimer, signaler, partager).
class QuestionDetailScreen extends ConsumerWidget {
  const QuestionDetailScreen({super.key, required this.xId});

  final String xId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final question = ref.watch(questionControllerProvider(xId));
    return Scaffold(
      appBar: AppBar(title: const Text('Question')),
      body: SafeArea(
        child: question.when(
          loading: () => const LoadingSpinner(),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(questionControllerProvider(xId)),
          ),
          data: (q) => RefreshIndicator(
            onRefresh: () =>
                ref.read(questionControllerProvider(xId).notifier).refresh(),
            child: _QuestionView(question: q),
          ),
        ),
      ),
    );
  }
}

class _QuestionView extends ConsumerStatefulWidget {
  const _QuestionView({required this.question});

  final Question question;

  @override
  ConsumerState<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends ConsumerState<_QuestionView> {
  bool _deleting = false;

  QuestionController get _controller =>
      ref.read(questionControllerProvider(widget.question.xId).notifier);

  Future<void> _delete() async {
    final confirmed = await confirmDeletion(
      context,
      title: 'Supprimer cette question ?',
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    final failure = await _controller.deleteQuestion();
    if (!mounted) return;
    setState(() => _deleting = false);
    if (failure != null) {
      showCommunityFailure(context, failure);
      return;
    }
    showCommunityMessage(context, 'Question supprimée.');
    // L'écran part de lui-même : la question n'existe plus.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  /// Retour au fil, filtré sur [tag].
  void _openTag(String tag) {
    ref.read(feedFiltersProvider.notifier).state =
        const FeedFilters().withTag(tag);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final textTheme = Theme.of(context).textTheme;
    final canEndorse =
        ref.watch(authControllerProvider.select((s) => s.user?.canEndorse)) ??
            false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text(q.title, style: textTheme.headlineSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FiliereChip(filiere: q.filiere),
            if (q.subject != null) Text(q.subject!, style: textTheme.bodySmall),
            for (final tag in q.tags)
              TagChip(tag: tag, onTap: () => _openTag(tag)),
            Text(
              '· ${plural(q.viewCount, 'vue')}${q.edited ? ' · modifiée' : ''}',
              style: textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 16),
        RichBody(text: q.body, selectable: true),
        if (q.imageUrl != null) ...[
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: PostImage(
              url: q.imageUrl!,
              maxHeight: 360,
              semanticLabel: 'Photo de l’exercice jointe à la question',
            ),
          ),
        ],
        const SizedBox(height: 14),
        PostSocial(
          type: PostType.question,
          xId: q.xId,
          likes: q.likes,
          commentCount: q.commentCount,
          isMine: q.isMine,
          actions: [
            ShareButton(
              title: q.title,
              questionXId: q.xId,
              count: q.shareCount,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 10),
        AuthorLine(author: q.author, time: q.createdAt),
        Wrap(
          spacing: 6,
          children: [
            if (q.isMine)
              PostLink(
                icon: Icons.edit_outlined,
                label: 'Modifier',
                onTap: () => context.push(AppRoutes.editQuestionOf(q.xId)),
              ),
            if (q.canDelete)
              PostLink(
                icon: Icons.delete_outline_rounded,
                label: 'Supprimer',
                danger: true,
                onTap: _deleting ? null : _delete,
              ),
            if (!q.isMine)
              PostLink(
                icon: Icons.flag_outlined,
                label: 'Signaler',
                onTap: () => showReportSheet(
                  context,
                  target: ReportTarget.question,
                  xId: q.xId,
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(plural(q.answers.length, 'réponse'), style: textTheme.titleLarge),
        if (q.answers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Pas encore de réponse. Partage la question sur WhatsApp à ta '
              'classe pour aller plus vite.',
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        for (final answer in q.answers)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AnswerItem(
              key: ValueKey(answer.xId),
              questionXId: q.xId,
              answer: answer,
              canAccept: q.isMine,
              canEndorse: canEndorse && !answer.isMine,
            ),
          ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Ta réponse', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Explique le raisonnement, pas seulement le résultat : '
                'c’est ce qui aide vraiment.',
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              AnswerComposer(
                hintText: 'Ton explication…',
                submitLabel: 'Publier ma réponse',
                minLines: 5,
                onSubmit: (body, imageUrl) async {
                  final failure = await _controller.postAnswer(
                    body: body,
                    imageUrl: imageUrl,
                  );
                  if (failure == null && context.mounted) {
                    showCommunityMessage(
                      context,
                      'Réponse publiée. Merci pour ton aide !',
                    );
                  }
                  return failure;
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
