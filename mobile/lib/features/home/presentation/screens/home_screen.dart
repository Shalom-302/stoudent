import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/time_ago.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/domain/entities/community_enums.dart';
import '../../../community/domain/entities/question.dart';
import '../../../community/presentation/controllers/feed_controller.dart';
import '../../../navigation/navigation_tab.dart';
import '../../../plus/domain/entities/plus_offer.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../../progress/presentation/controllers/progress_controller.dart';
import '../providers/home_providers.dart';

/// Onglet Accueil : le geste principal (photographier son exercice), un
/// résumé de progression, les questions de sa filière qui attendent une
/// réponse, sa bibliothèque et l'abonnement STOODENT+.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final textTheme = Theme.of(context).textTheme;
    // La filière et le niveau les plus à jour : ceux du profil, sinon ceux de
    // la session.
    final student = ref.watch(profileControllerProvider).valueOrNull;
    final filiere = student?.filiere ?? ref.watch(homeFiliereProvider);
    final level = student?.level ?? user.level;
    final libraryCode = libraryCodeOf(filiere);

    void openTab(AppTab tab) =>
        ref.read(navigationTabProvider.notifier).state = tab;

    Future<void> refresh() async {
      ref.invalidate(homeUnansweredProvider);
      await Future.wait([
        ref.read(progressControllerProvider.notifier).refresh(),
        ref.read(profileControllerProvider.notifier).refresh(),
        ref
            .read(homeUnansweredProvider.future)
            .then<void>((_) {}, onError: (_) {}),
      ]);
    }

    /// Ouvre un écran, puis remet à jour la liste au retour (la question a
    /// peut-être reçu une réponse, ou une nouvelle a été posée).
    Future<void> openThenRefresh(String location) async {
      await context.push(location);
      ref.invalidate(homeUnansweredProvider);
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            AppLogo(size: 30, showName: false),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                AppConstants.appName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text('Salut ${user.displayName}', style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (filiere != null)
                  _Chip(label: AppConstants.canonicalFiliere(filiere)),
                if (level != null && level.trim().isNotEmpty)
                  _Chip(label: level),
                if (filiere == null)
                  ActionChip(
                    label: const Text('Indique ta filière'),
                    avatar: const Icon(Icons.edit_outlined, size: 16),
                    onPressed: () => context.push(AppRoutes.editProfile),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _CameraCard(
              onCamera: () =>
                  openThenRefresh(AppRoutes.askQuestionWith(camera: true)),
              onWrite: () => openThenRefresh(AppRoutes.askQuestion),
            ),
            const SizedBox(height: 14),
            const _ProgressCard(),
            const SizedBox(height: 22),
            _SectionHeader(
              title: filiere == null
                  ? 'Questions sans réponse'
                  : 'Questions sans réponse dans ta filière',
              actionLabel: 'Tout voir',
              onAction: () {
                // Le fil s'ouvre déjà filtré : filière du membre, tri
                // « Sans réponse ».
                ref.read(feedFiltersProvider.notifier).state = FeedFilters(
                  filiere: filiere,
                  sort: QuestionSort.unanswered,
                );
                openTab(AppTab.questions);
              },
            ),
            _Unanswered(
              hasFiliere: filiere != null,
              onOpen: (xId) =>
                  openThenRefresh(AppRoutes.questionDetailOf(xId)),
              onSeeAll: () {
                ref.read(feedFiltersProvider.notifier).state =
                    const FeedFilters();
                openTab(AppTab.questions);
              },
            ),
            const SizedBox(height: 22),
            _ShortcutCard(
              icon: Icons.menu_book_outlined,
              title: libraryCode == null
                  ? 'Bibliothèque'
                  : 'Bibliothèque $libraryCode',
              subtitle: libraryCode == null
                  ? 'Sujets, corrigés et cours, filière par filière.'
                  : 'Sujets, corrigés et cours de ta filière, épreuve par '
                      'épreuve.',
              onTap: () => libraryCode == null
                  ? openTab(AppTab.library)
                  : context.push(AppRoutes.libraryFiliereOf(libraryCode)),
            ),
            const SizedBox(height: 10),
            _PlusCard(onTap: () => context.push(AppRoutes.plus)),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.infoFg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Le geste principal : photographier son exercice.
class _CameraCard extends StatelessWidget {
  const _CameraCard({required this.onCamera, required this.onWrite});

  final VoidCallback onCamera;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onCamera,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.photo_camera_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Photographier mon exercice',
                          style: AppTheme.display(
                            size: 17,
                            color: AppColors.surface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Une photo, ta question, et la communauté te '
                          'répond.',
                          style: textTheme.bodyMedium
                              ?.copyWith(color: AppColors.accentLight),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onWrite,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Ou écrire ma question'),
          ),
        ),
      ],
    );
  }
}

/// Résumé de progression : réputation, niveau, badges. Mène à l'écran
/// Progression.
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(progressControllerProvider);
    final reputation = ref.watch(
      profileControllerProvider.select((p) => p.valueOrNull?.reputation),
    );
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.progress),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Ma progression', style: textTheme.titleMedium),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              overview.when(
                loading: () => const SizedBox(
                  height: 48,
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
                error: (error, _) => _InlineError(
                  error: error,
                  onRetry: () =>
                      ref.read(progressControllerProvider.notifier).retry(),
                ),
                data: (data) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Stat(
                        value: reputation == null ? '–' : '$reputation',
                        label: 'Réputation',
                      ),
                    ),
                    Expanded(
                      child: _Stat(
                        value: '${data.progress.level.levelNumber}',
                        label: 'Niveau',
                      ),
                    ),
                    Expanded(
                      child: _Stat(
                        value: data.badges.isEmpty
                            ? '${data.badges.unlocked.length}'
                            : '${data.badges.unlocked.length} / '
                                '${data.badges.total}',
                        label: 'Badges',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppTheme.display(size: 22)),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Erreur d'une carte : le message et « Réessayer », sans prendre l'écran.
class _InlineError extends StatelessWidget {
  const _InlineError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is Failure
        ? (error as Failure).message
        : 'Une erreur inattendue est survenue.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

/// Les questions de la filière qui attendent une réponse (3 au plus).
class _Unanswered extends ConsumerWidget {
  const _Unanswered({
    required this.hasFiliere,
    required this.onOpen,
    required this.onSeeAll,
  });

  final bool hasFiliere;
  final ValueChanged<String> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(homeUnansweredProvider);
    final textTheme = Theme.of(context).textTheme;

    Widget frame(Widget child) => Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
        );

    return questions.when(
      loading: () => frame(
        const SizedBox(
          height: 96,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      ),
      error: (error, _) => frame(
        Padding(
          padding: const EdgeInsets.all(16),
          child: _InlineError(
            error: error,
            onRetry: () => ref.invalidate(homeUnansweredProvider),
          ),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return frame(
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.successFg,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tout le monde a eu sa réponse',
                          style: textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasFiliere
                        ? 'Aucune question de ta filière n’attend de réponse '
                            'en ce moment. Va voir si une autre filière a '
                            'besoin de toi.'
                        : 'Aucune question n’attend de réponse en ce moment.',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: onSeeAll,
                    child: const Text('Voir toutes les questions'),
                  ),
                ],
              ),
            ),
          );
        }
        return frame(
          Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                _QuestionRow(
                  question: items[i],
                  onTap: () => onOpen(items[i].xId),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.question, required this.onTap});

  final Question question;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subject = question.subject;
    final meta = [
      question.author.pseudo,
      timeAgo(question.createdAt),
      if (subject != null && subject.isNotEmpty) subject,
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    question.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: AppColors.ink),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte STOODENT+ : mène à la vitrine de l'abonnement.
class _PlusCard extends StatelessWidget {
  const _PlusCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.pendingBg,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.pendingFg,
                size: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STOODENT+',
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.pendingFg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tes questions en priorité, des corrigés pas à pas. '
                      '${Formatters.fcfa(PlusOffer.monthlyPriceFcfa)} par '
                      'mois.',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.pendingFg),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.pendingFg,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
