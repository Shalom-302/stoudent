import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/library.dart';

/// Icône d'un type de document.
IconData resourceKindIcon(ResourceKind kind) {
  switch (kind) {
    case ResourceKind.sujet:
      return Icons.description_outlined;
    case ResourceKind.corrige:
      return Icons.fact_check_outlined;
    case ResourceKind.cours:
      return Icons.menu_book_outlined;
    case ResourceKind.td:
      return Icons.edit_note_rounded;
    case ResourceKind.autre:
      return Icons.folder_copy_outlined;
  }
}

/// Barre de couverture : part des épreuves qui ont au moins un document.
class CoverageBar extends StatelessWidget {
  const CoverageBar({super.key, required this.filiere});

  final FiliereCoverage filiere;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: filiere.coverageRatio,
            minHeight: 4,
            backgroundColor: AppColors.infoBg,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          filiere.coverageLabel,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// « 3 sujets d’examen », « 1 cours »… : le nombre de documents par type.
class KindChips extends StatelessWidget {
  const KindChips({super.key, required this.kinds});

  final KindCounts kinds;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final kind in ResourceKind.values)
          if ((kinds[kind] ?? 0) > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.infoBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${kinds[kind]} ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    TextSpan(text: kind.plural.toLowerCase()),
                  ],
                ),
                style: textTheme.bodySmall?.copyWith(color: AppColors.infoFg),
              ),
            ),
      ],
    );
  }
}

/// Encadré « Droits d'auteur » de la bibliothèque.
class CopyrightNote extends StatelessWidget {
  const CopyrightNote({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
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
              const Icon(Icons.balance_rounded, size: 16, color: AppColors.ink),
              const SizedBox(width: 6),
              Text('Droits d’auteur', style: textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'STOODENT ne copie aucun document : chaque fiche ouvre la page de '
            'son hébergeur, avec sa source et son auteur. Les droits restent '
            'à leurs auteurs.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Vous êtes l’auteur et souhaitez un retrait ? Signalez la fiche '
            '(motif « Je suis l’auteur, retirez-le »).',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Bloc « Il manque un document ? » avec le bouton « Proposer un document ».
class SuggestBlock extends StatelessWidget {
  const SuggestBlock({super.key, required this.onPropose});

  final VoidCallback onPropose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
          Text('Il manque un document ?', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Propose le lien d’un sujet, d’un cours ou d’un TD public.',
            style: textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onPropose,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Proposer un document'),
          ),
        ],
      ),
    );
  }
}
