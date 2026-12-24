import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/library.dart';
import 'library_widgets.dart';

/// Fiche d'un document : ce qu'il est, d'où il vient, et ses trois actions.
class ResourceCard extends StatelessWidget {
  const ResourceCard({
    super.key,
    required this.resource,
    required this.onOpen,
    required this.onAsk,
    required this.onReport,
    this.opening = false,
  });

  final Resource resource;
  final VoidCallback onOpen;
  final VoidCallback onAsk;
  final VoidCallback onReport;

  /// `true` pendant l'appel qui compte l'ouverture.
  final bool opening;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isSujet = resource.kind == ResourceKind.sujet;
    final subjectLine = [
      if (resource.subject != null) resource.subject!,
      if (resource.chapter != null) resource.chapter!,
    ].join(' · ');
    final credits = [
      'Source : ${resource.sourceLabel}',
      if (resource.originalAuthor != null) 'Auteur : ${resource.originalAuthor}',
      'Hébergé par ${resource.domain}',
      if (resource.openCount > 0)
        'consulté ${resource.openCount} fois sur STOODENT',
    ].join(' · ');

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isSujet ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: isSujet ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Icon(
                  resourceKindIcon(resource.kind),
                  size: 20,
                  color: isSujet ? AppColors.surface : AppColors.ink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          resource.kind.label.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: AppColors.ink,
                          ),
                        ),
                        if (resource.sessionYear != null)
                          Text(
                            '· SESSION ${resource.sessionYear}',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.infoBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            resource.filiere,
                            style: textTheme.labelSmall
                                ?.copyWith(color: AppColors.ink),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(resource.title, style: textTheme.titleMedium),
                    if (subjectLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subjectLine,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (resource.description != null) ...[
            const SizedBox(height: 8),
            Text(resource.description!, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.balance_rounded,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(credits, style: textTheme.bodySmall)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Proposé par ${resource.authorPseudo}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: opening ? null : onOpen,
              icon: const Icon(Icons.north_east_rounded, size: 18),
              label: Text(
                opening ? 'Ouverture…' : 'Ouvrir sur ${resource.domain}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onAsk,
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text(
                    'Poser une question',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onReport,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Signaler'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
