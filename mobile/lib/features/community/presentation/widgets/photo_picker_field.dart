import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/app_theme.dart';
import '../providers/community_providers.dart';
import 'community_ui.dart';
import 'post_image.dart';

/// Poids maximal d'une photo, comme sur le site.
const int maxPhotoMegabytes = 8;

/// Prend une photo ([ImageSource.camera]) ou en choisit une dans la galerie,
/// puis l'envoie. Renvoie le chemin servi par l'API, ou `null` si le membre
/// annule, si l'appareil refuse ou si l'envoi échoue (le motif est affiché).
Future<String?> pickAndUploadPhoto(
  BuildContext context,
  WidgetRef ref,
  ImageSource source, {
  ValueChanged<bool>? onUploading,
}) async {
  void unavailable() {
    if (!context.mounted) return;
    showCommunityMessage(
      context,
      source == ImageSource.camera
          ? 'Appareil photo indisponible. Autorise l’accès dans les '
              'réglages, ou choisis une photo de la galerie.'
          : 'Galerie indisponible. Autorise l’accès aux photos dans les '
              'réglages.',
    );
  }

  XFile? picked;
  try {
    // Réduite avant l'envoi : les réseaux mobiles sont parfois lents.
    picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 88,
    );
  } on PlatformException {
    unavailable();
    return null;
  } on MissingPluginException {
    // Plateforme sans appareil photo (bureau, tests).
    unavailable();
    return null;
  }
  if (picked == null || !context.mounted) return null;

  final bytes = await File(picked.path).length();
  if (!context.mounted) return null;
  if (bytes > maxPhotoMegabytes * 1024 * 1024) {
    showCommunityMessage(
      context,
      'Photo trop lourde ($maxPhotoMegabytes Mo maximum).',
    );
    return null;
  }

  onUploading?.call(true);
  final result = await ref.read(uploadImageUseCaseProvider)(picked.path);
  onUploading?.call(false);
  if (!context.mounted) return null;
  return result.fold(
    (failure) {
      showCommunityFailure(context, failure);
      return null;
    },
    (path) => path,
  );
}

/// Photo d'un exercice ou d'une solution manuscrite, prise avec l'appareil
/// ou choisie dans la galerie. Elle est envoyée dès qu'elle est choisie
/// (réencodée par le serveur, position GPS retirée) : publier n'envoie plus
/// que le chemin renvoyé par l'API.
class PhotoPickerField extends ConsumerStatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.value,
    required this.onChanged,
    this.onUploading,
    this.compact = false,
  });

  /// Chemin de la photo jointe, ou `null`.
  final String? value;
  final ValueChanged<String?> onChanged;

  /// Prévient le formulaire qu'un envoi est en cours (publication en attente).
  final ValueChanged<bool>? onUploading;

  /// Petit bouton des formulaires de réponse.
  final bool compact;

  @override
  ConsumerState<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends ConsumerState<PhotoPickerField> {
  bool _uploading = false;

  void _setUploading(bool value) {
    if (mounted) setState(() => _uploading = value);
    widget.onUploading?.call(value);
  }

  Future<void> _choose() async {
    if (_uploading) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final path = await pickAndUploadPhoto(
      context,
      ref,
      source,
      onUploading: _setUploading,
    );
    if (path != null && mounted) widget.onChanged(path);
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 8),
              child: PostImage(
                url: value,
                maxHeight: widget.compact ? 130 : 220,
                semanticLabel: 'Photo jointe',
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: Material(
                color: AppColors.ink,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => widget.onChanged(null),
                  child: const Tooltip(
                    message: 'Retirer la photo',
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final leading = _uploading
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.photo_camera_outlined);

    if (widget.compact) {
      return PillButton(
        leading: leading,
        label: _uploading ? 'Envoi de la photo…' : 'Ajouter une photo',
        onPressed: _uploading ? null : _choose,
      );
    }
    return InkWell(
      onTap: _uploading ? null : _choose,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.accentLight),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTheme.merge(
              data: const IconThemeData(color: AppColors.infoFg, size: 20),
              child: leading,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                _uploading
                    ? 'Envoi de la photo…'
                    : 'Prendre ou choisir une photo',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.infoFg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
