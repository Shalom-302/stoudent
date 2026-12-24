import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../shared/widgets/author_line.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/likes.dart';
import '../../domain/usecases/question_usecases.dart';
import '../../domain/usecases/social_usecases.dart';
import '../providers/community_providers.dart';
import 'comments_thread.dart';
import 'community_ui.dart';

/// Pseudo du membre connecté (pour écrire « Toi » dans « qui a aimé »).
final currentPseudoProvider = Provider<String?>((ref) {
  final pseudo =
      ref.watch(authControllerProvider.select((s) => s.user?.pseudo))?.trim();
  return (pseudo == null || pseudo.isEmpty) ? null : pseudo;
});

/// « 👍 Utile » : le vote que les étudiants reconnaissent ; « Pas utile »
/// reste disponible, discret. Réappuyer sur son choix le retire.
class VoteControl extends ConsumerStatefulWidget {
  const VoteControl({
    super.key,
    required this.type,
    required this.xId,
    required this.likes,
    required this.onChanged,
    this.disabled = false,
  });

  final PostType type;
  final String xId;
  final Likes likes;

  /// On ne vote pas pour son propre contenu.
  final bool disabled;

  /// Reçoit l'état recalculé après la réponse du serveur.
  final ValueChanged<Likes> onChanged;

  @override
  ConsumerState<VoteControl> createState() => _VoteControlState();
}

class _VoteControlState extends ConsumerState<VoteControl> {
  bool _pending = false;

  Future<void> _cast(int direction) async {
    if (_pending) return;
    setState(() => _pending = true);
    final result = await ref.read(castVoteUseCaseProvider)(
      (
        type: widget.type,
        xId: widget.xId,
        currentVote: widget.likes.myVote,
        direction: direction,
      ),
    );
    if (!mounted) return;
    setState(() => _pending = false);
    result.fold(
      (failure) => showCommunityFailure(context, failure),
      (vote) => widget.onChanged(
        widget.likes.afterVote(
          score: vote.score,
          myVote: vote.myVote,
          me: ref.read(currentPseudoProvider),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final likes = widget.likes;
    final enabled = !widget.disabled && !_pending;
    final liked = likes.myVote == 1;
    final disliked = likes.myVote == -1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          toggled: liked,
          label: 'Utile, ${likes.score}',
          excludeSemantics: true,
          child: PillButton(
            leading: const Text('👍', style: TextStyle(fontSize: 14)),
            label: 'Utile',
            count: likes.score,
            filled: liked,
            tooltip: widget.disabled
                ? 'Tu ne peux pas voter pour ton propre contenu'
                : 'Cette publication m’a aidé',
            onPressed: enabled ? () => _cast(1) : null,
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          onPressed: enabled ? () => _cast(-1) : null,
          tooltip: 'Pas utile',
          visualDensity: VisualDensity.compact,
          isSelected: disliked,
          style: IconButton.styleFrom(
            backgroundColor: disliked ? AppColors.ink : null,
            foregroundColor:
                disliked ? AppColors.surface : AppColors.textSecondary,
            disabledForegroundColor: AppColors.accentLight,
          ),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
      ],
    );
  }
}

/// « 🙏 Merci » sur une réponse : de la gratitude, distincte du vote.
class ThanksButton extends ConsumerStatefulWidget {
  const ThanksButton({
    super.key,
    required this.answerXId,
    required this.count,
    required this.thanked,
    this.disabled = false,
  });

  final String answerXId;
  final int count;
  final bool thanked;

  /// On ne se remercie pas soi-même.
  final bool disabled;

  @override
  ConsumerState<ThanksButton> createState() => _ThanksButtonState();
}

class _ThanksButtonState extends ConsumerState<ThanksButton> {
  late int _count = widget.count;
  late bool _thanked = widget.thanked;
  bool _pending = false;

  @override
  void didUpdateWidget(covariant ThanksButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count ||
        oldWidget.thanked != widget.thanked ||
        oldWidget.answerXId != widget.answerXId) {
      _count = widget.count;
      _thanked = widget.thanked;
    }
  }

  Future<void> _toggle() async {
    if (_pending) return;
    setState(() => _pending = true);
    final result = await ref.read(toggleThanksUseCaseProvider)(widget.answerXId);
    if (!mounted) return;
    setState(() {
      _pending = false;
      result.fold((_) {}, (thanks) {
        _count = thanks.thanksCount;
        _thanked = thanks.thanked;
      });
    });
    result.fold((failure) => showCommunityFailure(context, failure), (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return PillButton(
      leading: const Text('🙏', style: TextStyle(fontSize: 14)),
      label: 'Merci',
      count: _count > 0 ? _count : null,
      selected: _thanked,
      tooltip: widget.disabled ? 'C’est ta réponse' : 'Remercier l’auteur',
      onPressed: widget.disabled || _pending ? null : _toggle,
    );
  }
}

/// Ouvre WhatsApp avec le titre et le lien de la question, prêts à envoyer
/// au groupe de la classe, et compte le partage.
class ShareButton extends ConsumerStatefulWidget {
  const ShareButton({
    super.key,
    required this.title,
    required this.questionXId,
    required this.count,
    this.compact = false,
  });

  final String title;
  final String questionXId;
  final int count;

  /// Libellé court (« Partager ») pour la barre d'actions du fil.
  final bool compact;

  @override
  ConsumerState<ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends ConsumerState<ShareButton> {
  late int _count = widget.count;
  bool _pending = false;

  @override
  void didUpdateWidget(covariant ShareButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) _count = widget.count;
  }

  Future<void> _share() async {
    if (_pending) return;
    setState(() => _pending = true);
    // Le partage est compté d'abord ; un échec du compteur n'empêche pas
    // d'ouvrir WhatsApp.
    final result =
        await ref.read(shareQuestionUseCaseProvider)(widget.questionXId);
    if (!mounted) return;
    setState(() {
      _pending = false;
      result.fold((_) {}, (count) => _count = count);
    });
    final uri = questionShareUri(
      title: widget.title,
      xId: widget.questionXId,
    );
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      showCommunityMessage(
        context,
        'Impossible d’ouvrir WhatsApp sur cet appareil.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PillButton(
      leading: const Icon(Icons.share_outlined),
      label: widget.compact ? 'Partager' : 'Partager sur WhatsApp',
      count: _count > 0 ? _count : null,
      tooltip: 'Partager sur WhatsApp',
      onPressed: _pending ? null : _share,
    );
  }
}

/// « 👍 Toi, Awa et 12 autres trouvent ça utile » ; toucher la ligne ouvre
/// la liste complète.
class LikersLine extends ConsumerWidget {
  const LikersLine({
    super.key,
    required this.type,
    required this.xId,
    required this.likes,
  });

  final PostType type;
  final String xId;
  final Likes likes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentence = likes.sentence(me: ref.watch(currentPseudoProvider));
    if (sentence == null) return const SizedBox.shrink();
    return InkWell(
      onTap: () => showLikersSheet(context, type: type, xId: xId),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('👍', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                sentence,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.infoFg,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Liste complète de ceux qui ont trouvé la publication utile.
Future<void> showLikersSheet(
  BuildContext context, {
  required PostType type,
  required String xId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _LikersSheet(type: type, xId: xId),
  );
}

final _likersProvider =
    FutureProvider.autoDispose.family<LikersList, PostTarget>((ref, target) async {
  final result = await ref.watch(getLikersUseCaseProvider)(target);
  return result.fold((failure) => throw failure, (list) => list);
});

class _LikersSheet extends ConsumerWidget {
  const _LikersSheet({required this.type, required this.xId});

  final PostType type;
  final String xId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PostTarget target = (type: type, xId: xId);
    final likers = ref.watch(_likersProvider(target));
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('👍 Ont trouvé ça utile', style: textTheme.titleMedium),
            ),
            Flexible(
              child: likers.when(
                loading: () => const SizedBox(
                  height: 120,
                  child: LoadingSpinner(),
                ),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(_likersProvider(target)),
                ),
                data: (list) => list.items.isEmpty
                    ? const Center(
                        child: EmptyState(
                          icon: Icons.thumb_up_alt_outlined,
                          title: 'Personne pour l’instant',
                          message: 'Sois le premier à trouver ça utile.',
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 12),
                        children: [
                          for (final author in list.items)
                            ListTile(
                              dense: true,
                              leading: AuthorAvatar(pseudo: author.pseudo),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      author.pseudo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (author.isTeacher) ...[
                                    const SizedBox(width: 6),
                                    const TeacherBadge(),
                                  ],
                                ],
                              ),
                              subtitle: Text(author.studyLine ?? 'Membre'),
                            ),
                          if (list.total > list.items.length)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                              child: Text(
                                'et ${list.total - list.items.length} autres',
                                style: textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barre sociale d'une publication, la même dans le fil et sur la page de
/// la question : « qui a aimé », 👍 Utile, commenter, puis les boutons
/// propres à la publication ([actions]) ; le fil de commentaires s'ouvre
/// dessous.
class PostSocial extends StatefulWidget {
  const PostSocial({
    super.key,
    required this.type,
    required this.xId,
    required this.likes,
    required this.commentCount,
    required this.isMine,
    this.actions = const [],
    this.statsBuilder,
    this.divider = false,
  });

  final PostType type;
  final String xId;
  final Likes likes;
  final int commentCount;
  final bool isMine;

  /// Boutons ajoutés après « Commenter » (Merci, Répondre, Partager…).
  final List<Widget> actions;

  /// Compteurs affichés à droite de « qui a aimé » ; reçoit le nombre de
  /// commentaires à jour.
  final Widget Function(BuildContext context, int commentCount)? statsBuilder;

  /// Trait de séparation au-dessus des boutons (cartes du fil).
  final bool divider;

  @override
  State<PostSocial> createState() => _PostSocialState();
}

class _PostSocialState extends State<PostSocial> {
  late Likes _likes = widget.likes;
  late int _comments = widget.commentCount;
  bool _open = false;

  @override
  void didUpdateWidget(covariant PostSocial oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Les données rechargées du serveur remplacent l'état local.
    if (oldWidget.likes != widget.likes) _likes = widget.likes;
    if (oldWidget.commentCount != widget.commentCount) {
      _comments = widget.commentCount;
    }
    if (oldWidget.xId != widget.xId) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.statsBuilder?.call(context, _comments);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_likes.likeCount > 0 || stats != null)
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LikersLine(
                    type: widget.type,
                    xId: widget.xId,
                    likes: _likes,
                  ),
                ),
              ),
              if (stats != null) ...[const SizedBox(width: 8), stats],
            ],
          ),
        if (widget.divider) ...[
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
        ] else
          const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            VoteControl(
              type: widget.type,
              xId: widget.xId,
              likes: _likes,
              disabled: widget.isMine,
              onChanged: (likes) => setState(() => _likes = likes),
            ),
            Semantics(
              button: true,
              expanded: _open,
              label: _comments > 0
                  ? 'Commenter, ${plural(_comments, 'commentaire')}'
                  : 'Commenter',
              excludeSemantics: true,
              child: PillButton(
                leading: const Icon(Icons.mode_comment_outlined),
                label: 'Commenter',
                count: _comments > 0 ? _comments : null,
                selected: _open,
                onPressed: () => setState(() => _open = !_open),
              ),
            ),
            ...widget.actions,
          ],
        ),
        if (_open)
          CommentsThread(
            type: widget.type,
            xId: widget.xId,
            onCount: (count) => setState(() => _comments = count),
          ),
      ],
    );
  }
}
