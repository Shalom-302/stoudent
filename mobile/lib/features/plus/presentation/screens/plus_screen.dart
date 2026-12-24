import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/plus_offer.dart';

/// Vitrine de l'abonnement STOODENT+ : avantages et prix. Aucun paiement,
/// aucun appel à l'API : le bouton reste désactivé tant que le paiement
/// Mobile Money n'est pas ouvert.
class PlusScreen extends StatelessWidget {
  const PlusScreen({super.key});

  static const List<IconData> _icons = [
    Icons.bolt_rounded,
    Icons.format_list_numbered_rounded,
    Icons.download_for_offline_outlined,
    Icons.route_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const benefits = PlusOffer.benefits;

    return Scaffold(
      appBar: AppBar(title: const Text('STOODENT+')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: AppColors.surface,
                    size: 30,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Passe devant, révise mieux',
                    style: AppTheme.display(size: 22, color: AppColors.surface),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'L’abonnement qui te donne la priorité auprès des '
                    'professeurs et de quoi préparer tes épreuves.',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.accentLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < benefits.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.border),
                      _BenefitRow(
                        icon: _icons[i % _icons.length],
                        benefit: benefits[i],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      Text(
                        Formatters.fcfa(PlusOffer.monthlyPriceFcfa),
                        style: AppTheme.display(size: 26),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('par mois', style: textTheme.bodyMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Payé par Mobile Money.',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  // Désactivé : aucun paiement n'est simulé.
                  const FilledButton(
                    onPressed: null,
                    child: Text('Bientôt disponible'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.pendingBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      PlusOffer.paymentSoonMessage,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.pendingFg,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'L’entraide reste gratuite : poser une question, répondre et '
              'ouvrir la bibliothèque ne coûtent rien.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.benefit});

  final IconData icon;
  final PlusBenefit benefit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: AppColors.successFg, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  benefit.title,
                  style: textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  benefit.detail,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
