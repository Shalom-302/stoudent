import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_logo.dart';

/// Écran d'accueil des visiteurs non connectés : la promesse en trois
/// points, puis une seule porte d'entrée : le numéro WhatsApp (le compte
/// est créé à la première connexion).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: AppLogo(size: 52, showName: false),
              ),
              const SizedBox(height: 24),
              Text(
                AppConstants.appTagline,
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 28),
              const _Promise(
                icon: Icons.forum_outlined,
                title: 'Pose ta question, reçois des réponses',
                text: 'Photo de l\'exercice, formules : les étudiants de ta '
                    'filière te répondent.',
              ),
              const _Promise(
                icon: Icons.menu_book_outlined,
                title: 'Prépare ton BTS',
                text: 'Le programme officiel, les sujets, corrigés et cours '
                    'de chaque épreuve.',
              ),
              const _Promise(
                icon: Icons.verified_outlined,
                title: 'Des réponses fiables',
                text: 'Votées par la communauté, validées par des '
                    'professeurs.',
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => context.push(AppRoutes.register),
                child: const Text('Créer mon compte'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => context.push(AppRoutes.login),
                child: const Text('J\'ai déjà un compte'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une ligne de la promesse : icône + titre + phrase.
class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  text,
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
