import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/library.dart';
import '../controllers/library_controllers.dart';
import '../widgets/library_widgets.dart';

/// Onglet « Bibliothèque » : le programme officiel du BTS, filière par
/// filière, celle du membre en premier.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(programmeOverviewControllerProvider);
    final memberFiliere =
        ref.watch(authControllerProvider.select((s) => s.user?.filiere));

    Future<void> refresh() =>
        ref.read(programmeOverviewControllerProvider.notifier).refresh();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque'),
        actions: [
          IconButton(
            tooltip: 'Proposer un document',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push(AppRoutes.proposeResource),
          ),
        ],
      ),
      body: overview.when(
        loading: () => const LoadingSpinner(),
        error: (error, _) => ErrorView(error: error, onRetry: refresh),
        data: (data) => RefreshIndicator(
          onRefresh: refresh,
          child: _Programme(overview: data, memberFiliere: memberFiliere),
        ),
      ),
    );
  }
}

class _Programme extends StatelessWidget {
  const _Programme({required this.overview, required this.memberFiliere});

  final ProgrammeOverview overview;
  final String? memberFiliere;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final own = overview.ownFiliere(memberFiliere);
    final mine = memberFiliere?.trim() ?? '';
    // Un membre hors BTS (université, prépa, école) a son propre rayon.
    final outsideBts = mine.isNotEmpty && own == null;

    void openFiliere(FiliereCoverage f) =>
        context.push(AppRoutes.libraryFiliereOf(f.code));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Text(
          outsideBts
              ? 'Les cours, TD et sujets de ta filière.'
              : 'Le programme officiel de ta filière, épreuve par épreuve.',
          style: textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          'Pour le BTS : les épreuves et coefficients du MESRS, et pour '
          'chacune les sujets, corrigés, cours et TD qui la préparent. '
          '${overview.totalDocuments} documents, source et auteur toujours '
          'cités.',
          style:
              textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        if (own != null) ...[
          _OwnFiliereCard(filiere: own, onTap: () => openFiliere(own)),
          const SizedBox(height: 22),
        ],
        if (outsideBts) ...[
          _OutsideBtsCard(
            filiere: mine,
            onTap: () => context.push(AppRoutes.libraryDocumentsOf(mine)),
          ),
          const SizedBox(height: 22),
        ],
        if (overview.filieres.isEmpty)
          const EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Programme indisponible',
            message: 'Aucune filière n’est encore publiée. Reviens bientôt.',
          ),
        for (final family in ProgrammeFamily.values) ...[
          if (overview
              .ofFamily(family, memberFiliere: memberFiliere)
              .isNotEmpty) ...[
            Text(family.label, style: textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final f
                in overview.ofFamily(family, memberFiliere: memberFiliere))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FiliereTile(
                  filiere: f,
                  isMine: f == own,
                  onTap: () => openFiliere(f),
                ),
              ),
            const SizedBox(height: 14),
          ],
        ],
        if (overview.source.isNotEmpty)
          Text(
            'Épreuves et coefficients : ${overview.source}.',
            style: textTheme.bodySmall,
          ),
        const SizedBox(height: 18),
        SuggestBlock(
          onPropose: () => context.push(AppRoutes.proposeResource),
        ),
        const SizedBox(height: 12),
        const CopyrightNote(),
      ],
    );
  }
}

/// Carte « Ta filière », en tête de l'onglet.
class _OwnFiliereCard extends StatelessWidget {
  const _OwnFiliereCard({required this.filiere, required this.onTap});

  final FiliereCoverage filiere;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TA FILIÈRE',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(filiere.label, style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${filiere.coverageLabel} · ${filiere.documentsLabel}',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rayon d'une filière hors BTS : ses documents, sans programme officiel.
class _OutsideBtsCard extends StatelessWidget {
  const _OutsideBtsCard({required this.filiere, required this.onTap});

  final String filiere;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        title: Text(
          AppConstants.filiereLabel(filiere),
          style: textTheme.titleMedium,
        ),
        subtitle: const Text('Ta filière : voir les documents partagés'),
        trailing: const Icon(Icons.arrow_forward_rounded, color: AppColors.ink),
      ),
    );
  }
}

class _FiliereTile extends StatelessWidget {
  const _FiliereTile({
    required this.filiere,
    required this.isMine,
    required this.onTap,
  });

  final FiliereCoverage filiere;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: isMine ? AppColors.primary : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(filiere.code, style: textTheme.titleMedium),
                  if (isMine) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Ta filière',
                      style: textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                  const Spacer(),
                  Text(filiere.documentsLabel, style: textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                filiere.name,
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              CoverageBar(filiere: filiere),
            ],
          ),
        ),
      ),
    );
  }
}
