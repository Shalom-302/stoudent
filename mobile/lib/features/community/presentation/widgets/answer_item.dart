import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/error/failures.dart';
import '../../../../shared/widgets/author_line.dart';
import '../../../../shared/widgets/rich_body.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/question.dart';
import '../controllers/question_controller.dart';
import 'answer_composer.dart';
import 'community_ui.dart';
import 'post_image.dart';
import 'report_sheet.dart';
import 'social_controls.dart';

/// Une réponse sur la page de la question, avec ses actions : 👍, Merci,
/// commenter, meilleure réponse (auteur de la question), validation (prof),
/// modifier ou supprimer (auteur de la réponse), signaler (les autres).
class AnswerItem extends ConsumerStatefulWidget {
  const AnswerItem({
    super.key,
    required this.questionXId,
    required this.answer,
    required this.canAccept,
    required this.canEndorse,
  });

  final String questionXId;
  final Answer answer;

  /// Le membre est l'auteur de la question.
  final bool canAccept;

  /// Le membre est professeur vérifié (ou admin) et n'a pas écrit la réponse.
  final bool canEndorse;

  @override
  ConsumerState<AnswerItem> createState() => _AnswerItemState();
}

class _AnswerItemState extends ConsumerState<AnswerItem> {
  bool _editing = false;
  bool _busy = false;

  QuestionController get _controller =>
      ref.read(questionControllerProvider(widget.questionXId).notifier);

  /// Lance [action] (une seule à la fois) et affiche son échec éventuel.
  Future<void> _run(
    Future<Object?> Function() action, {
    String? success,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final failure = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure is Failure) {
      showCommunityFailure(context, failure);
    } else if (success != null) {
      showCommunityMessage(context, success);
    }
  }

  Future<void> _delete() async {
    final confirmed = await confirmDeletion(
      context,
      title: 'Supprimer ta réponse ?',
    );
    if (!confirmed || !mounted) return;
    await _run(
      () => _controller.deleteAnswer(widget.answer.xId),
      success: 'Réponse supprimée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.answer;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: a.isAccepted ? AppColors.successBg : AppColors.surface,
        border: Border.all(
          color: a.isAccepted ? AppColors.successFg : AppColors.border,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (a.isAccepted || a.teacherEndorsed) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (a.isAccepted) const AnswerBadge.accepted(),
                if (a.teacherEndorsed) const AnswerBadge.endorsed(),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (_editing)
            AnswerComposer(
              initialBody: a.body,
              initialImageUrl: a.imageUrl,
              submitLabel: 'Enregistrer',
              pendingLabel: 'Enregistrement…',
              minLines: 5,
              onCancel: () => setState(() => _editing = false),
              onSubmit: (body, imageUrl) async {
                final failure = await _controller.updateAnswer(
                  answerXId: a.xId,
                  body: body,
                  imageUrl: imageUrl,
                );
                if (failure == null && context.mounted) {
                  setState(() => _editing = false);
                  showCommunityMessage(context, 'Réponse modifiée.');
                }
                return failure;
              },
            )
          else ...[
            RichBody(text: a.body, selectable: true),
            if (a.imageUrl != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: PostImage(
                  url: a.imageUrl!,
                  maxHeight: 360,
                  semanticLabel: 'Photo jointe à la réponse',
                ),
              ),
            ],
          ],
          const SizedBox(height: 10),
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
              if (widget.canAccept)
                PillButton(
                  leading: const Icon(Icons.check_rounded),
                  label: a.isAccepted
                      ? 'Meilleure réponse'
                      : 'Choisir comme meilleure réponse',
                  filled: a.isAccepted,
                  selectedColor: AppColors.successFg,
                  onPressed: _busy
                      ? null
                      : () => _run(() => _controller.toggleAccept(a.xId)),
                ),
              if (widget.canEndorse)
                PillButton(
                  leading: const Icon(Icons.school_outlined),
                  label: a.teacherEndorsed
                      ? 'Retirer la validation'
                      : 'Valider (prof)',
                  selected: a.teacherEndorsed,
                  onPressed: _busy
                      ? null
                      : () => _run(() => _controller.toggleEndorse(a.xId)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          AuthorLine(author: a.author, time: a.createdAt),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              if (a.edited)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('modifiée', style: textTheme.bodySmall),
                ),
              if (a.isMine && !_editing) ...[
                PostLink(
                  icon: Icons.edit_outlined,
                  label: 'Modifier',
                  onTap: () => setState(() => _editing = true),
                ),
                PostLink(
                  icon: Icons.delete_outline_rounded,
                  label: 'Supprimer',
                  danger: true,
                  onTap: _busy ? null : _delete,
                ),
              ],
              if (!a.isMine)
                PostLink(
                  icon: Icons.flag_outlined,
                  label: 'Signaler',
                  onTap: () => showReportSheet(
                    context,
                    target: ReportTarget.answer,
                    xId: a.xId,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
