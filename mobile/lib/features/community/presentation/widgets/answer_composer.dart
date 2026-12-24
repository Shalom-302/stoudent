import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../domain/usecases/answer_usecases.dart';
import 'community_ui.dart';
import 'photo_picker_field.dart';

/// Formulaire d'une réponse : texte (formules et code permis) et photo
/// facultative. Sert à répondre depuis le fil, depuis la page de la
/// question, et à modifier sa réponse.
class AnswerComposer extends StatefulWidget {
  const AnswerComposer({
    super.key,
    required this.onSubmit,
    this.onCancel,
    this.initialBody = '',
    this.initialImageUrl,
    this.submitLabel = 'Publier',
    this.pendingLabel = 'Publication…',
    this.hintText = 'Explique le raisonnement, pas seulement le résultat…',
    this.minLines = 4,
    this.autofocus = false,
  });

  /// Publie ; renvoie `null` si c'est fait, sinon l'échec à afficher.
  final Future<Failure?> Function(String body, String? imageUrl) onSubmit;

  /// Affiche « Annuler » quand il est fourni.
  final VoidCallback? onCancel;
  final String initialBody;
  final String? initialImageUrl;
  final String submitLabel;
  final String pendingLabel;
  final String hintText;
  final int minLines;
  final bool autofocus;

  @override
  State<AnswerComposer> createState() => _AnswerComposerState();
}

class _AnswerComposerState extends State<AnswerComposer> {
  late final _body = TextEditingController(text: widget.initialBody);
  late String? _imageUrl = widget.initialImageUrl;
  bool _uploading = false;
  bool _pending = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pending) return;
    if (_uploading) {
      showCommunityMessage(
        context,
        'Patiente, la photo est en cours d’envoi.',
      );
      return;
    }
    final problem = answerBodyProblem(_body.text);
    if (problem != null) {
      showCommunityMessage(context, problem);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _pending = true);
    final failure = await widget.onSubmit(_body.text.trim(), _imageUrl);
    if (!mounted) return;
    setState(() => _pending = false);
    if (failure != null) {
      showCommunityFailure(context, failure);
      return;
    }
    _body.clear();
    setState(() => _imageUrl = null);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _body,
          minLines: widget.minLines,
          maxLines: 12,
          maxLength: AppConstants.postBodyMax,
          autofocus: widget.autofocus,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: widget.hintText,
            counterText: '',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 6),
        const FormattingHint(),
        const SizedBox(height: 10),
        PhotoPickerField(
          value: _imageUrl,
          compact: true,
          onChanged: (value) => setState(() => _imageUrl = value),
          onUploading: (value) {
            if (mounted) setState(() => _uploading = value);
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            if (widget.onCancel != null)
              TextButton(
                onPressed: _pending ? null : widget.onCancel,
                child: const Text('Annuler'),
              ),
            FilledButton(
              onPressed: _pending || _uploading ? null : _submit,
              child: Text(_pending ? widget.pendingLabel : widget.submitLabel),
            ),
          ],
        ),
      ],
    );
  }
}
