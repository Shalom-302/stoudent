import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';

/// Photo jointe à une question ou une réponse.
///
/// - chemin de l'API (`/api/v1/community/uploads/…`) ou URL : image réseau ;
/// - `mock://…` : énoncé dessiné du jeu de démonstration (aucun réseau) ;
/// - autre chose : fichier de l'appareil (photo choisie en mode démonstration).
///
/// Si l'image ne peut pas être chargée, un repli discret la remplace.
class PostImage extends StatelessWidget {
  const PostImage({
    super.key,
    required this.url,
    this.maxHeight = 280,
    this.semanticLabel = 'Photo de l’exercice',
    this.onTap,
    this.zoomable = true,
  });

  final String url;
  final double maxHeight;
  final String semanticLabel;

  /// Remplace l'ouverture en plein écran (ex. ouvrir la question).
  final VoidCallback? onTap;

  /// Toucher la photo l'ouvre en plein écran, avec zoom.
  final bool zoomable;

  static bool isDemo(String url) => url.startsWith('mock://');

  static bool isRemote(String url) =>
      url.startsWith('http://') ||
      url.startsWith('https://') ||
      url.startsWith('/api/');

  Widget _image({required BoxFit fit, required bool full}) {
    if (isDemo(url)) {
      // Défilement neutralisé : évite tout débordement si le texte est agrandi.
      return SingleChildScrollView(
        physics: full ? null : const NeverScrollableScrollPhysics(),
        child: _DemoExercise(compact: !full),
      );
    }
    Widget fallback(BuildContext context, Object error, StackTrace? stack) =>
        const _ImageFallback();
    if (isRemote(url)) {
      return Image.network(
        AppEnvironment.mediaUrl(url),
        fit: fit,
        semanticLabel: semanticLabel,
        errorBuilder: fallback,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const SizedBox(
                height: 140,
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
      );
    }
    return Image.file(
      File(url),
      fit: fit,
      semanticLabel: semanticLabel,
      errorBuilder: fallback,
    );
  }

  void _openFull(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: AppColors.primaryDark,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(child: _image(fit: BoxFit.contain, full: true)),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Fermer',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tap = onTap ?? (zoomable ? () => _openFull(context) : null);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: InkWell(
            onTap: tap,
            child: _image(fit: BoxFit.contain, full: false),
          ),
        ),
      ),
    );
  }
}

/// Repli quand la photo ne se charge pas (hors ligne, fichier disparu).
class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      alignment: Alignment.center,
      color: AppColors.infoBg,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 6),
          Text(
            'Photo indisponible pour le moment',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// « Photo » du jeu de démonstration : une feuille d'énoncé dessinée, pour
/// que l'APK de démonstration montre une question avec photo sans réseau.
class _DemoExercise extends StatelessWidget {
  const _DemoExercise({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    const line = TextStyle(
      fontFamily: 'serif',
      fontSize: 13.5,
      height: 1.5,
      color: AppColors.ink,
    );
    return Container(
      width: double.infinity,
      color: AppColors.pendingBg,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'EXERCICE 3 — AMORTISSEMENTS',
            style: line.copyWith(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            'La société IVOIRE TRANSIT acquiert le 1er avril N un véhicule '
            'utilitaire pour 12 000 000 F HT, amortissable en linéaire '
            'sur 5 ans.',
            style: line,
            maxLines: compact ? 4 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
          ),
          const SizedBox(height: 6),
          const Text('1. Calculer le taux d’amortissement.', style: line),
          const Text('2. Calculer la première annuité.', style: line),
          if (!compact)
            const Text(
              '3. Présenter le tableau d’amortissement complet.',
              style: line,
            ),
        ],
      ),
    );
  }
}
