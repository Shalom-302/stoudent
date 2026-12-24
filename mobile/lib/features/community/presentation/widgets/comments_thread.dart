import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/time_ago.dart';
import '../../../../shared/widgets/author_line.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../providers/community_providers.dart';
import 'community_ui.dart';
import 'report_sheet.dart';

/// Commentaires courts sous une question ou une réponse, chargés à
/// l'ouverture. Ce n'est pas une réponse : ni vote ni réputation,
/// 600 caractères au plus.
class CommentsThread extends ConsumerStatefulWidget {
  const CommentsThread({
    super.key,
    required this.type,
    required this.xId,
    required this.onCount,
  });

  final PostType type;
  final String xId;

  /// Reçoit le nombre de commentaires après un ajout ou une suppression.
  final ValueChanged<int> onCount;

  @override
  ConsumerState<CommentsThread> createState() => _CommentsThreadState();
}

class _CommentsThreadState extends ConsumerState<CommentsThread> {
  final _draft = TextEditingController();
  List<PostComment>? _items;
  Failure? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _draft.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final result = await ref.read(getCommentsUseCaseProvider)(
      (type: widget.type, xId: widget.xId),
    );
    if (!mounted) return;
    setState(() {
      result.fold((failure) => _error = failure, (items) => _items = items);
    });
  }

  bool get _canSend =>
      !_sending && _draft.text.trim().length >= AppConstants.commentMin;

  Future<void> _send() async {
    if (!_canSend) return;
    setState(() => _sending = true);
    final result = await ref.read(postCommentUseCaseProvider)(
      (type: widget.type, xId: widget.xId, body: _draft.text),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    result.fold(
      (failure) => showCommunityFailure(context, failure),
      (posted) {
        _draft.clear();
        setState(() => _items = [...?_items, posted.comment]);
        widget.onCount(posted.commentCount);
      },
    );
  }

  Future<void> _delete(PostComment comment) async {
    final confirmed = await confirmDeletion(
      context,
      title: 'Supprimer ce commentaire ?',
    );
    if (!confirmed || !mounted) return;
    final result = await ref.read(deleteCommentUseCaseProvider)(comment.xId);
    if (!mounted) return;
    result.fold(
      (failure) => showCommunityFailure(context, failure),
      (count) {
        setState(() {
          _items = [
            for (final c in _items ?? const <PostComment>[])
              if (c.xId != comment.xId) c,
          ];
        });
        widget.onCount(count);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final items = _items;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (items == null && _error == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_error!.message, style: textTheme.bodySmall),
                  ),
                  TextButton(onPressed: _load, child: const Text('Réessayer')),
                ],
              ),
            ),
          if (items != null && items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Aucun commentaire pour l’instant.',
                style: textTheme.bodySmall,
              ),
            ),
          if (items != null)
            for (final comment in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CommentTile(
                  comment: comment,
                  onDelete: () => _delete(comment),
                ),
              ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _draft,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: AppConstants.commentMax,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: textTheme.bodyMedium,
                  decoration: const InputDecoration(
                    hintText: 'Ajouter un commentaire…',
                    counterText: '',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _canSend ? _send : null,
                tooltip: 'Envoyer le commentaire',
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, required this.onDelete});

  final PostComment comment;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final author = comment.author;
    final meta = [
      if (author.isTeacher) 'Prof',
      if (author.filiere != null) author.filiere!,
      timeAgo(comment.createdAt),
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthorAvatar(pseudo: author.pseudo, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: textTheme.bodySmall,
                  children: [
                    TextSpan(
                      text: author.pseudo,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(text: ' · $meta'),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(comment.body, style: textTheme.bodyMedium),
              Align(
                alignment: Alignment.centerLeft,
                child: comment.isMine
                    ? PostLink(
                        icon: Icons.delete_outline_rounded,
                        label: 'Supprimer',
                        danger: true,
                        onTap: onDelete,
                      )
                    : PostLink(
                        icon: Icons.flag_outlined,
                        label: 'Signaler',
                        onTap: () => showReportSheet(
                          context,
                          target: ReportTarget.comment,
                          xId: comment.xId,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
