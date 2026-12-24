import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/error/failures.dart';

/// Petits composants et aides partagés par les écrans de la communauté.

/// Message bref en bas de l'écran.
void showCommunityMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Affiche le message d'un échec (le serveur parle français).
void showCommunityFailure(BuildContext context, Failure failure) =>
    showCommunityMessage(context, failure.message);

/// Demande une confirmation avant une suppression. Renvoie `true` si le
/// membre confirme.
Future<bool> confirmDeletion(
  BuildContext context, {
  required String title,
  String? message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// « 3 réponses », « 1 commentaire ».
String plural(int count, String word) => '$count $word${count > 1 ? 's' : ''}';

/// Étiquette de la filière d'une question.
class FiliereChip extends StatelessWidget {
  const FiliereChip({super.key, required this.filiere});

  final String filiere;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        filiere,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

/// « #merise » ; touchable quand [onTap] est fourni (filtre le fil).
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.tag, this.onTap});

  final String tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '#$tag',
        style: const TextStyle(fontSize: 11.5, color: AppColors.infoFg),
      ),
    );
    if (onTap == null) return chip;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: chip,
    );
  }
}

/// Badge d'une réponse : « Meilleure réponse » (vert) ou « Validée par un
/// professeur » (noir).
class AnswerBadge extends StatelessWidget {
  const AnswerBadge.accepted({super.key, this.compact = false})
      : label = 'Meilleure réponse',
        icon = Icons.check_rounded,
        color = AppColors.successFg;

  const AnswerBadge.endorsed({super.key, this.compact = false})
      : label = compact ? 'Validée prof' : 'Validée par un professeur',
        icon = Icons.school_rounded,
        color = AppColors.ink;

  final String label;
  final IconData icon;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.surface),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.surface,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton « pilule » des barres d'actions (Utile, Merci, Commenter…).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.leading,
    this.count,
    this.filled = false,
    this.selected = false,
    this.onPressed,
    this.tooltip,
    this.selectedColor = AppColors.ink,
  });

  final String label;

  /// Icône ou émoji placé avant le libellé.
  final Widget? leading;

  /// Compteur affiché en gras après le libellé (`null` = rien).
  final int? count;

  /// Fond plein (choix actif fort : 👍 donné, meilleure réponse choisie).
  final bool filled;

  /// Contour marqué (panneau ouvert, « Merci » donné).
  final bool selected;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// Couleur du fond plein.
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = filled ? AppColors.surface : AppColors.ink;
    final child = Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: filled
            ? selectedColor
            : (selected ? AppColors.infoBg : AppColors.surface),
        shape: StadiumBorder(
          side: BorderSide(
            color: filled
                ? selectedColor
                : (selected ? AppColors.ink : AppColors.border),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    IconTheme.merge(
                      data: IconThemeData(size: 17, color: foreground),
                      child: leading!,
                    ),
                    if (label.isNotEmpty || count != null)
                      const SizedBox(width: 6),
                  ],
                  if (label.isNotEmpty)
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: foreground,
                        ),
                      ),
                    ),
                  if (count != null) ...[
                    if (label.isNotEmpty) const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip, child: child);
  }
}

/// Petit lien d'action sous une publication (Modifier, Supprimer, Signaler).
class PostLink extends StatelessWidget {
  const PostLink({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Comment écrire une formule et du code ; sous chaque zone de texte.
class FormattingHint extends StatelessWidget {
  const FormattingHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Formule : entoure-la de \$, par ex. \$f_e > 2 f_{max}\$ · '
      'code : entoure-le de ```',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
