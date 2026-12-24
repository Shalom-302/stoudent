import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/progress.dart';

/// Icône Material d'un badge, d'après le nom d'icône du catalogue.
IconData badgeIcon(String name) {
  switch (name) {
    case 'footprints':
      return Icons.directions_walk_rounded;
    case 'waves':
      return Icons.waves_rounded;
    case 'activity':
      return Icons.show_chart_rounded;
    case 'shield-check':
      return Icons.verified_user_outlined;
    case 'sliders-horizontal':
      return Icons.tune_rounded;
    case 'trophy':
      return Icons.emoji_events_outlined;
    case 'target':
      return Icons.track_changes_rounded;
    case 'zap':
      return Icons.bolt_rounded;
    default:
      return Icons.workspace_premium_outlined;
  }
}

/// Un badge du mur : obtenu (en couleur, avec sa date) ou à débloquer
/// (cadenas, avec l'XP à gagner).
class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.achievement});

  final Achievement achievement;

  String get _footnote {
    if (achievement.unlocked) {
      final date = achievement.unlockedAt;
      if (date == null) return 'Débloqué';
      final day = '${date.day}'.padLeft(2, '0');
      final month = '${date.month}'.padLeft(2, '0');
      return 'Débloqué le $day/$month/${date.year}';
    }
    return achievement.xpReward > 0
        ? '+${achievement.xpReward} XP à la clé'
        : 'Verrouillé';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unlocked = achievement.unlocked;
    final description = achievement.description;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked ? AppColors.successBg : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: unlocked ? AppColors.successBg : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: unlocked ? AppColors.surface : AppColors.infoBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              unlocked ? badgeIcon(achievement.icon) : Icons.lock_outline_rounded,
              size: unlocked ? 22 : 18,
              color: unlocked ? AppColors.successFg : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: unlocked ? AppColors.ink : AppColors.infoFg,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  _footnote,
                  style: textTheme.bodySmall?.copyWith(
                    color: unlocked
                        ? AppColors.successFg
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
