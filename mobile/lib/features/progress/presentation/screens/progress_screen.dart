import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../domain/entities/progress.dart';
import '../controllers/progress_controller.dart';
import '../widgets/badge_tile.dart';

/// Écran Progression : chiffres clés (réputation dans la communauté, niveau
/// et expériences du labo virtuel) puis mur de badges.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(progressControllerProvider);
    // La réputation vient du profil (`/students/me`) : la progression de
    // l'API ne parle que du labo.
    final reputation = ref.watch(
      profileControllerProvider.select((p) => p.valueOrNull?.reputation),
    );

    Future<void> refresh() async {
      await Future.wait([
        ref.read(progressControllerProvider.notifier).refresh(),
        ref.read(profileControllerProvider.notifier).refresh(),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Ma progression')),
      body: SafeArea(
        child: overview.when(
          loading: () => const LoadingSpinner(),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () =>
                ref.read(progressControllerProvider.notifier).retry(),
          ),
          data: (data) => RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                const _SectionTitle('Dans la communauté'),
                _ReputationCard(reputation: reputation),
                const SizedBox(height: 22),
                const _SectionTitle('Au labo virtuel'),
                _LevelCard(level: data.progress.level),
                const SizedBox(height: 10),
                _KeyFigures(progress: data.progress, badges: data.badges),
                if (data.progress.labUntouched) ...[
                  const SizedBox(height: 10),
                  const _Note(
                    'Tu n’as pas encore commencé d’expérience. Le labo '
                    'virtuel s’ouvre sur le site, et chaque expérience '
                    'validée rapporte des XP et des badges.',
                  ),
                ],
                for (final lab in data.progress.labs) ...[
                  const SizedBox(height: 10),
                  _LabCard(lab: lab),
                ],
                const SizedBox(height: 22),
                _SectionTitle(
                  'Badges',
                  trailing: data.badges.isEmpty ? null : data.badges.summary,
                ),
                ..._badgeWall(data.badges),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _badgeWall(BadgeWall badges) {
    if (badges.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.emoji_events_outlined,
          title: 'Pas encore de badge à gagner',
          message: 'Les badges apparaîtront ici dès qu’ils seront publiés.',
        ),
      ];
    }
    return [
      const _SubTitle('Obtenus'),
      if (badges.unlocked.isEmpty)
        const _Note(
          'Aucun badge pour l’instant. Valide ta première expérience au '
          'labo virtuel pour débloquer « Premiers pas ».',
        ),
      for (final badge in badges.unlocked) ...[
        BadgeTile(achievement: badge),
        const SizedBox(height: 8),
      ],
      if (badges.locked.isNotEmpty) ...[
        const SizedBox(height: 8),
        const _SubTitle('À débloquer'),
        for (final badge in badges.locked) ...[
          BadgeTile(achievement: badge),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: textTheme.titleMedium)),
          if (trailing != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                trailing!,
                style: const TextStyle(
                  color: AppColors.successFg,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubTitle extends StatelessWidget {
  const _SubTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: AppColors.infoFg),
      ),
    );
  }
}

/// Réputation STOODENT et la façon dont elle se gagne (règles du serveur).
class _ReputationCard extends StatelessWidget {
  const _ReputationCard({required this.reputation});

  final int? reputation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                reputation == null ? '–' : '$reputation',
                style: AppTheme.display(size: 30, color: AppColors.surface),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'points de réputation',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.accentLight),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '+10 quand ta réponse est jugée utile, +15 si elle est choisie '
            'comme la meilleure, +5 pour une question utile, +2 par merci.',
            style:
                textTheme.bodySmall?.copyWith(color: AppColors.accentLight),
          ),
        ],
      ),
    );
  }
}

/// Niveau d'XP : numéro, titre, barre d'avancement vers le niveau suivant.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level});

  final LevelProgress level;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Niveau ${level.levelNumber}',
                  style: AppTheme.display(size: 22),
                ),
              ),
              if (level.title.isNotEmpty)
                Flexible(
                  child: Text(
                    level.title,
                    textAlign: TextAlign.end,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.successFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _Bar(fraction: level.fraction),
          const SizedBox(height: 8),
          Text(
            '${level.totalXp} XP · encore ${level.xpForNextLevel} XP avant '
            'le niveau ${level.levelNumber + 1}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 8,
        backgroundColor: AppColors.infoBg,
        color: AppColors.successFg,
      ),
    );
  }
}

/// Les trois chiffres du tableau de bord du site : expériences, score, badges.
class _KeyFigures extends StatelessWidget {
  const _KeyFigures({required this.progress, required this.badges});

  final Progress progress;
  final BadgeWall badges;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Figure(
              value: '${progress.completedExperiments} / '
                  '${progress.totalExperiments}',
              label: 'Expériences validées',
              hint: '${progress.inProgressExperiments} en cours',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Figure(
              value: '${progress.averageScore}',
              label: 'Score moyen',
              hint: 'sur 100',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Figure(
              value: '${progress.achievementsUnlocked}',
              label: 'Badges obtenus',
              hint: badges.isEmpty ? null : 'sur ${badges.total}',
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label, this.hint});

  final String value;
  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTheme.display(size: 20)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
          ),
          if (hint != null) Text(hint!, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _LabCard extends StatelessWidget {
  const _LabCard({required this.lab});

  final LabProgress lab;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final empty = lab.totalExperiments == 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lab.labName,
                  style: textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (!empty)
                Text('${lab.progressPercent} %', style: textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 10),
          if (empty)
            Text('Aucune expérience publiée pour l’instant.',
                style: textTheme.bodySmall)
          else ...[
            _Bar(fraction: lab.fraction),
            const SizedBox(height: 8),
            Text(
              '${lab.completedExperiments} / ${lab.totalExperiments} '
              'expériences · ${lab.xpEarned} XP gagnés',
              style: textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
