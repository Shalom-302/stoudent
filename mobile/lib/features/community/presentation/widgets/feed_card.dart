import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../shared/widgets/author_line.dart';
import '../../../../shared/widgets/rich_body.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/question.dart';
import '../controllers/feed_controller.dart';
import '../providers/community_providers.dart';
import 'answer_composer.dart';
import 'community_ui.dart';
import 'post_image.dart';
import 'social_controls.dart';

/// Une question dans le fil : aimer, commenter, répondre et partager sans
/// quitter le fil, avec la meilleure réponse déjà lisible dessous.
class FeedCard extends ConsumerStatefulWidget {
  const FeedCard({
    super.key,
    required this.question,
    required this.onOpen,
    required this.onTag,
  });

  final Question question;

  /// Ouvre la page de la question.
  final VoidCallback onOpen;

  /// Filtre le fil sur un tag.
  final ValueChanged<String> onTag;

  @override
  ConsumerState<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends ConsumerState<FeedCard> {
  bool _answering = false;

  Future<void> _afterAnswer() async {
    if (!mounted) return;
    setState(() => _answering = false);
    showCommunityMessage(context, 'Réponse publiée. Merci pour ton aide !');
    await ref.read(feedControllerProvider.notifier).refreshSilently();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PostHeader(
            author: q.author,
            time: q.createdAt,
            trailing: FiliereChip(filiere: q.filiere),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: widget.onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(q.title, style: textTheme.titleMedium),
                if (q.excerpt.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    q.excerpt,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.infoFg),
                  ),
                ],
              ],
            ),
          ),
          if (q.imageUrl != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: PostImage(
                url: q.imageUrl!,
                maxHeight: 240,
                onTap: widget.onOpen,
              ),
            ),
          ],
          if (q.subject != null || q.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (q.subject != null)
                  Text(q.subject!, style: textTheme.bodySmall),
                for (final tag in q.tags)
                  TagChip(tag: tag, onTap: () => widget.onTag(tag)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          PostSocial(
            type: PostType.question,
            xId: q.xId,
            likes: q.likes,
            commentCount: q.commentCount,
            isMine: q.isMine,
            divider: true,
            statsBuilder: (context, comments) => _Stats(
              answers: q.answerCount,
              comments: comments,
              shares: q.shareCount,
              views: q.viewCount,
            ),
            actions: [
              if (!q.isMine)
                PillButton(
                  leading: const Icon(Icons.edit_outlined),
                  label: 'Répondre',
                  filled: _answering,
                  onPressed: () => setState(() => _answering = !_answering),
                ),
              ShareButton(
                title: q.title,
                questionXId: q.xId,
                count: q.shareCount,
                compact: true,
              ),
            ],
          ),
          if (_answering) ...[
            const SizedBox(height: 12),
            AnswerComposer(
              autofocus: true,
              onCancel: () => setState(() => _answering = false),
              onSubmit: (body, imageUrl) async {
                final result = await ref.read(postAnswerUseCaseProvider)(
                  (questionXId: q.xId, body: body, imageUrl: imageUrl),
                );
                final failure = result.getLeft().toNullable();
                if (failure == null) await _afterAnswer();
                return failure;
              },
            ),
          ],
          if (q.topAnswer != null) ...[
            const SizedBox(height: 14),
            _TopAnswer(
              answer: q.topAnswer!,
              answerCount: q.answerCount,
              onOpen: widget.onOpen,
            ),
          ] else if (!_answering) ...[
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text('Pas encore de réponse.', style: textTheme.bodySmall),
                if (!q.isMine)
                  InkWell(
                    onTap: () => setState(() => _answering = true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Sois le premier à aider',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// « 2 réponses · 3 commentaires · 1 partage · 👁 148 ».
class _Stats extends StatelessWidget {
  const _Stats({
    required this.answers,
    required this.comments,
    required this.shares,
    required this.views,
  });

  final int answers;
  final int comments;
  final int shares;
  final int views;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5);
    final parts = [
      if (answers > 0) plural(answers, 'réponse'),
      if (comments > 0) plural(comments, 'commentaire'),
      if (shares > 0) plural(shares, 'partage'),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 190),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          if (parts.isNotEmpty) Text('${parts.join(' · ')} ·', style: style),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.visibility_outlined,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 3),
              Text(
                '$views',
                style: style,
                semanticsLabel: plural(views, 'vue'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// La réponse que la page de la question met en premier, lisible et
/// actionnable depuis le fil.
class _TopAnswer extends StatelessWidget {
  const _TopAnswer({
    required this.answer,
    required this.answerCount,
    required this.onOpen,
  });

  final Answer answer;
  final int answerCount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final a = answer;
    final textTheme = Theme.of(context).textTheme;
    final accent = a.isAccepted
        ? AppColors.successFg
        : (a.teacherEndorsed ? AppColors.ink : AppColors.accentLight);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Stack(
        children: [
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PostHeader(author: a.author, time: a.createdAt),
                if (a.isAccepted || a.teacherEndorsed) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (a.isAccepted)
                        const AnswerBadge.accepted(compact: true),
                      if (a.teacherEndorsed)
                        const AnswerBadge.endorsed(compact: true),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                RichBody(text: a.excerpt, style: textTheme.bodyMedium),
                if (a.imageUrl != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PostImage(
                      url: a.imageUrl!,
                      maxHeight: 200,
                      semanticLabel: 'Photo jointe à la réponse',
                      onTap: onOpen,
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        answerCount > 1
                            ? 'Lire la suite · voir les $answerCount réponses'
                            : 'Lire la suite',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ),
                PostSocial(
                  type: PostType.answer,
                  xId: a.xId,
                  likes: a.likes,
                  commentCount: a.commentCount,
                  isMine: a.isMine,
                  actions: [
                    ThanksButton(
                      answerXId: a.xId,
                      count: a.thanksCount,
                      thanked: a.myThanks,
                      disabled: a.isMine,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 4,
            child: ColoredBox(color: accent),
          ),
        ],
      ),
    );
  }
}
