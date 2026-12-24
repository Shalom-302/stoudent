import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/library.dart';
import '../controllers/library_controllers.dart';
import '../widgets/library_widgets.dart';

/// Écran « Filière » : les épreuves officielles et ce qui prépare chacune.
class FiliereScreen extends ConsumerWidget {
  const FiliereScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programme = ref.watch(programmeFiliereControllerProvider(code));

    Future<void> refresh() =>
        ref.read(programmeFiliereControllerProvider(code).notifier).refresh();

    return Scaffold(
      appBar: AppBar(title: Text(code)),
      body: programme.when(
        loading: () => const LoadingSpinner(),
        error: (error, _) => ErrorView(error: error, onRetry: refresh),
        data: (data) => RefreshIndicator(
          onRefresh: refresh,
          child: _Epreuves(filiere: data),
        ),
      ),
    );
  }
}

class _Epreuves extends StatelessWidget {
  const _Epreuves({required this.filiere});

  final ProgrammeFiliere filiere;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    void propose({String? subject}) {
      context.push(
        Uri(
          path: AppRoutes.proposeResource,
          queryParameters: {
            'filiere': filiere.code,
            if (subject != null) 'subject': subject,
          },
        ).toString(),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Text(filiere.label, style: textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          '${filiere.epreuves.length} épreuves officielles · total des '
          'coefficients ${filiere.coefficients} · filière '
          '${filiere.family.apiValue}',
          style:
              textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (filiere.epreuves.isEmpty)
          EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Aucune épreuve publiée',
            message:
                'Le programme de cette filière n’est pas encore détaillé. Tu '
                'peux déjà proposer un document.',
            actionLabel: 'Proposer un document',
            onAction: propose,
          ),
        for (final e in filiere.epreuves)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _EpreuveCard(
              epreuve: e,
              totalCoefficients: filiere.coefficients,
              onTap: () => context.push(
                AppRoutes.libraryDocumentsOf(filiere.code, epreuve: e.name),
              ),
              onPropose: () => propose(subject: e.name),
            ),
          ),
        if (filiere.otherTotal > 0)
          Material(
            color: AppColors.infoBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(
                AppRoutes.libraryDocumentsOf(filiere.code, other: true),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Autres documents de la filière',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Anciens sujets, cours complémentaires… qui ne se '
                      'rattachent pas à une épreuve précise.',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    KindChips(kinds: filiere.otherKinds),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        if (filiere.source.isNotEmpty)
          Text(
            'Épreuves et coefficients : ${filiere.source}.',
            style: textTheme.bodySmall,
          ),
        const SizedBox(height: 18),
        SuggestBlock(onPropose: propose),
      ],
    );
  }
}

class _EpreuveCard extends StatelessWidget {
  const _EpreuveCard({
    required this.epreuve,
    required this.totalCoefficients,
    required this.onTap,
    required this.onPropose,
  });

  final Epreuve epreuve;
  final int totalCoefficients;
  final VoidCallback onTap;
  final VoidCallback onPropose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final weight = epreuve.weightPercent(totalCoefficients);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(epreuve.name, style: textTheme.titleMedium),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'coef ${epreuve.coefficient}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.surface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Épreuve ${epreuve.nature.apiValue}'
                '${weight > 0 ? ' · $weight % de la note' : ''}',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (epreuve.isEmpty) ...[
                Text(
                  'Pas encore de document. Tu en connais un ? Propose-le.',
                  style: textTheme.bodySmall,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onPropose,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Proposer un document'),
                  ),
                ),
              ] else
                KindChips(kinds: epreuve.kinds),
            ],
          ),
        ),
      ),
    );
  }
}
