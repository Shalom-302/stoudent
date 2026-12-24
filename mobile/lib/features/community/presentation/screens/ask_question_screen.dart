import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../controllers/feed_controller.dart';
import '../providers/community_providers.dart';
import '../widgets/community_ui.dart';
import '../widgets/question_form.dart';

/// Écran « Poser une question ». [title], [filiere] et [subject] préremplissent
/// le formulaire quand on vient d'une fiche de la bibliothèque. [openCamera]
/// lance l'appareil photo dès l'arrivée (bouton « Photographier mon
/// exercice » de l'accueil).
class AskQuestionScreen extends ConsumerWidget {
  const AskQuestionScreen({
    super.key,
    this.title,
    this.filiere,
    this.subject,
    this.openCamera = false,
  });

  final String? title;
  final String? filiere;
  final String? subject;
  final bool openCamera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Poser une question')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Une bonne question explique ce que tu as déjà essayé. '
                'Tu auras une meilleure réponse.',
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              child: QuestionForm(
                defaultTitle: title,
                defaultFiliere: filiere,
                defaultSubject: subject,
                openCamera: openCamera,
                submitLabel: 'Publier la question',
                pendingLabel: 'Publication…',
                onOpenQuestion: (xId) =>
                    context.push(AppRoutes.questionDetailOf(xId)),
                onSubmit: (draft) async {
                  final result =
                      await ref.read(askQuestionUseCaseProvider)(draft);
                  return result.fold((failure) => failure, (xId) {
                    // La nouvelle question doit apparaître en tête du fil.
                    ref.invalidate(feedControllerProvider);
                    ref.invalidate(communityMetaProvider);
                    if (context.mounted) {
                      showCommunityMessage(
                        context,
                        'Question publiée. Partage-la sur WhatsApp pour une '
                        'réponse plus rapide.',
                      );
                      // Le formulaire laisse sa place à la question publiée.
                      context.pushReplacement(AppRoutes.questionDetailOf(xId));
                    }
                    return null;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
