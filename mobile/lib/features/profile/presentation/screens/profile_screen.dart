import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/student.dart';
import '../controllers/profile_controller.dart';

/// Onglet « Profil » : qui je suis sur STOODENT, et les portes vers la
/// modification du profil, le compte, le labo, les règles et la sortie.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _openSite(BuildContext context, String url) async {
    var launched = false;
    try {
      launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir ce lien sur cet appareil.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final profile = ref.watch(profileControllerProvider);
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    Future<void> refresh() =>
        ref.read(profileControllerProvider.notifier).refresh();

    // La filière la plus à jour : celle du profil, sinon celle de la session.
    final filiere = profile.valueOrNull?.filiere ?? user.filiere;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            profile.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: LoadingSpinner(),
              ),
              error: (error, _) => ErrorView(error: error, onRetry: refresh),
              data: (student) => _Identity(student: student, user: user),
            ),
            if (AppEnvironment.useMockData) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pendingBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  'Mode démonstration : les données affichées sont des '
                  'exemples enregistrés dans l’application.',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.pendingFg, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 18),
            _LinkGroup(
              children: [
                _LinkTile(
                  icon: Icons.emoji_events_outlined,
                  label: 'Ma progression',
                  subtitle: 'Réputation, niveau et badges',
                  onTap: () => context.push(AppRoutes.progress),
                ),
                _LinkTile(
                  icon: Icons.workspace_premium_outlined,
                  label: 'STOODENT+',
                  subtitle: 'Tes questions en priorité',
                  onTap: () => context.push(AppRoutes.plus),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _LinkGroup(
              children: [
                _LinkTile(
                  icon: Icons.edit_outlined,
                  label: 'Modifier mon profil',
                  onTap: () => context.push(AppRoutes.editProfile),
                ),
                _LinkTile(
                  icon: Icons.lock_outline_rounded,
                  label: 'Compte',
                  subtitle: 'Mot de passe, numéro WhatsApp, suppression',
                  onTap: () => context.push(AppRoutes.account),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _LinkGroup(
              children: [
                if (AppConstants.labIsFor(filiere))
                  _LinkTile(
                    icon: Icons.science_outlined,
                    label: 'Labo virtuel',
                    subtitle: 'S’ouvre dans le navigateur',
                    external: true,
                    onTap: () => _openSite(context, AppConstants.labUrl),
                  ),
                _LinkTile(
                  icon: Icons.gavel_rounded,
                  label: 'Règles',
                  external: true,
                  onTap: () => _openSite(context, AppConstants.rulesUrl),
                ),
                _LinkTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Confidentialité',
                  external: true,
                  onTap: () => _openSite(context, AppConstants.privacyUrl),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              // Les fils du profil et des notifications observent le compte
              // connecté : ils repartent de zéro d'eux-mêmes.
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).logout(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Se déconnecter'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte d'identité : pseudo, type de membre, réputation, filière, niveau,
/// établissement.
class _Identity extends StatelessWidget {
  const _Identity({required this.student, required this.user});

  final Student student;
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = student.displayName;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
        .join();
    final contact = (student.phone ?? '').isNotEmpty
        ? formatPhone(student.phone)
        : (student.email ?? '');
    final filiere = student.filiere;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primary,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: textTheme.titleLarge),
                    if (student.fullName.isNotEmpty &&
                        student.fullName != name) ...[
                      const SizedBox(height: 2),
                      Text(student.fullName, style: textTheme.bodyMedium),
                    ],
                    if (contact.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(contact, style: textTheme.bodySmall),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Badge(label: student.memberType.label),
                        if (user.canEndorse)
                          _Badge(label: user.roleLabel, strong: true),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            children: [
              Text(
                '${student.reputation}',
                style: AppTheme.display(size: 26, color: AppColors.surface),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'réputation STOODENT',
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppColors.accentLight),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _InfoRow(
                label: 'Filière',
                value: filiere == null
                    ? null
                    : AppConstants.filiereLabel(filiere),
              ),
              const Divider(height: 1, color: AppColors.border),
              _InfoRow(label: 'Niveau', value: student.level),
              const Divider(height: 1, color: AppColors.border),
              _InfoRow(label: 'Établissement', value: student.institution),
              if (student.bio != null) ...[
                const Divider(height: 1, color: AppColors.border),
                _InfoRow(label: 'Bio', value: student.bio),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: strong ? AppColors.successBg : AppColors.infoBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: strong ? AppColors.successFg : AppColors.infoFg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = value?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              text.isEmpty ? 'Non renseigné' : text,
              style: textTheme.bodyMedium?.copyWith(
                color: text.isEmpty ? AppColors.textSecondary : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkGroup extends StatelessWidget {
  const _LinkGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.external = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  /// `true` : le lien s'ouvre dans le navigateur.
  final bool external;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.ink),
      title: Text(
        label,
        style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(
        external ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
        size: 20,
        color: AppColors.textSecondary,
      ),
    );
  }
}
