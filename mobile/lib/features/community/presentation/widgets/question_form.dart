import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../shared/widgets/filiere_field.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_enums.dart';
import '../../domain/entities/community_misc.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/question_draft.dart';
import '../controllers/feed_controller.dart';
import '../providers/community_providers.dart';
import 'community_ui.dart';
import 'photo_picker_field.dart';

/// Formulaire « Poser une question » ou, avec [initial], « Modifier la
/// question » : titre, détail, photo, filière, matière, tags.
class QuestionForm extends ConsumerStatefulWidget {
  const QuestionForm({
    super.key,
    required this.submitLabel,
    required this.pendingLabel,
    required this.onSubmit,
    this.initial,
    this.defaultTitle,
    this.defaultFiliere,
    this.defaultSubject,
    this.openCamera = false,
    this.onOpenQuestion,
  });

  /// Question à modifier ; `null` pour une nouvelle question.
  final Question? initial;

  /// Champs préremplis d'une nouvelle question (depuis la bibliothèque).
  final String? defaultTitle;
  final String? defaultFiliere;
  final String? defaultSubject;

  /// Lance l'appareil photo dès l'ouverture du formulaire.
  final bool openCamera;

  final String submitLabel;
  final String pendingLabel;

  /// Publie ; renvoie `null` si c'est fait, sinon l'échec à afficher.
  final Future<Failure?> Function(QuestionDraft draft) onSubmit;

  /// Ouvre une question ressemblante proposée sous le titre.
  final ValueChanged<String>? onOpenQuestion;

  @override
  ConsumerState<QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends ConsumerState<QuestionForm> {
  /// Délai après la dernière frappe avant de chercher les doublons.
  static const _similarDelay = Duration(milliseconds: 400);

  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _filiere;
  late final TextEditingController _subject;
  late final TextEditingController _tags;
  String? _imageUrl;
  bool _uploading = false;
  bool _pending = false;

  Timer? _debounce;
  String _similarFor = '';
  List<Question> _similar = const [];

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final q = widget.initial;
    // Par défaut, la filière du membre.
    final mine = ref.read(authControllerProvider).user?.filiere ?? '';
    _title = TextEditingController(text: q?.title ?? widget.defaultTitle ?? '');
    _body = TextEditingController(text: q?.body ?? '');
    _filiere = TextEditingController(
      text: q?.filiere ?? widget.defaultFiliere ?? mine,
    );
    _subject = TextEditingController(
      text: q?.subject ?? widget.defaultSubject ?? '',
    );
    _tags = TextEditingController(text: q?.tags.join(', ') ?? '');
    _imageUrl = q?.imageUrl;
    _subject.addListener(() => setState(() {}));
    if (!_editing) {
      _title.addListener(_scheduleSimilar);
      _scheduleSimilar();
    }
    if (widget.openCamera && !_editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openCamera());
    }
  }

  /// « Photographier mon exercice » : l'appareil photo s'ouvre sans attendre
  /// que le champ photo, plus bas dans le formulaire, soit affiché.
  Future<void> _openCamera() async {
    if (!mounted || _imageUrl != null) return;
    final path = await pickAndUploadPhoto(
      context,
      ref,
      ImageSource.camera,
      onUploading: (value) {
        if (mounted) setState(() => _uploading = value);
      },
    );
    if (path != null && mounted) setState(() => _imageUrl = path);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    _filiere.dispose();
    _subject.dispose();
    _tags.dispose();
    super.dispose();
  }

  /// Anti-doublons : propose les questions proches pendant la saisie du titre.
  void _scheduleSimilar() {
    _debounce?.cancel();
    _debounce = Timer(_similarDelay, _loadSimilar);
  }

  Future<void> _loadSimilar() async {
    final title = _title.text.trim();
    if (title == _similarFor) return;
    if (title.length < AppConstants.questionTitleMin) {
      _similarFor = title;
      if (mounted && _similar.isNotEmpty) setState(() => _similar = const []);
      return;
    }
    final result = await ref.read(getQuestionsUseCaseProvider)(
      QuestionQuery(search: title, sort: QuestionSort.votes, size: 5),
    );
    // Le titre a changé pendant l'appel : ce résultat est périmé.
    if (!mounted || _title.text.trim() != title) return;
    _similarFor = title;
    setState(() {
      _similar = result.fold((_) => const [], (paged) => paged.items);
    });
  }

  QuestionDraft get _draft => QuestionDraft(
        title: _title.text.trim(),
        body: _body.text.trim(),
        filiere: _filiere.text.trim(),
        subject: _subject.text.trim().isEmpty ? null : _subject.text.trim(),
        tags: QuestionDraft.parseTags(_tags.text),
        imageUrl: _imageUrl,
      );

  Future<void> _submit() async {
    if (_pending) return;
    final draft = _draft;
    final problem = draft.problem;
    if (problem != null) {
      showCommunityMessage(context, problem);
      return;
    }
    if (_uploading) {
      showCommunityMessage(context, 'Patiente, la photo est en cours d’envoi.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _pending = true);
    final failure = await widget.onSubmit(draft);
    if (!mounted) return;
    setState(() => _pending = false);
    if (failure != null) showCommunityFailure(context, failure);
  }

  Widget _label(String text, {bool optional = false}) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          style: textTheme.labelLarge?.copyWith(fontSize: 14),
          children: [
            if (optional)
              TextSpan(
                text: ' (facultatif)',
                style: textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = ref.watch(communityMetaProvider).valueOrNull;
    final typed = _subject.text.trim().toLowerCase();
    final subjects = [
      for (final s in meta?.subjects ?? const <String>[])
        if (s.toLowerCase() != typed && s.toLowerCase().contains(typed)) s,
    ].take(8).toList();
    final tagCount = QuestionDraft.parseTags(_tags.text).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _label('Titre'),
        TextField(
          controller: _title,
          maxLength: AppConstants.questionTitleMax,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText:
                'Ex. Comment passer du MCD au MLD avec une association n,n ?',
            hintMaxLines: 2,
          ),
        ),
        if (_similar.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ces questions ressemblent à la tienne :',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final q in _similar)
                  InkWell(
                    onTap: widget.onOpenQuestion == null
                        ? null
                        : () => widget.onOpenQuestion!(q.xId),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: q.title,
                              style: const TextStyle(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(
                              text: '   ${plural(q.answerCount, 'réponse')}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        _label('Ta question en détail'),
        TextField(
          controller: _body,
          maxLength: AppConstants.postBodyMax,
          minLines: 7,
          maxLines: 16,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Énoncé, ce que tu as essayé, où tu bloques.\n'
                'Entoure le code avec ``` pour le garder lisible.',
            hintMaxLines: 4,
            counterText: '',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 6),
        const FormattingHint(),
        const SizedBox(height: 20),
        _label('Photo de l’exercice', optional: true),
        PhotoPickerField(
          value: _imageUrl,
          onChanged: (value) => setState(() => _imageUrl = value),
          onUploading: (value) {
            if (mounted) setState(() => _uploading = value);
          },
        ),
        const SizedBox(height: 6),
        Text(
          'JPEG, PNG ou WebP, $maxPhotoMegabytes Mo max. La position GPS de '
          'la photo est supprimée.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        FiliereField(controller: _filiere),
        const SizedBox(height: 16),
        TextField(
          controller: _subject,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Matière (facultatif)',
            hintText: 'Bases de données',
            counterText: '',
            prefixIcon: Icon(Icons.menu_book_outlined),
          ),
        ),
        if (subjects.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final subject in subjects)
                  ActionChip(
                    label: Text(subject),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _subject.text = subject,
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        TextField(
          controller: _tags,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Tags',
            hintText: 'merise, mcd, sql',
            helperText: 'Séparés par des virgules, '
                '${AppConstants.maxTags} maximum.',
            errorText: tagCount > AppConstants.maxTags
                ? '${AppConstants.maxTags} tags maximum.'
                : null,
            prefixIcon: const Icon(Icons.tag_rounded),
          ),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: _pending || _uploading ? null : _submit,
          child: Text(_pending ? widget.pendingLabel : widget.submitLabel),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _pending ? null : () => Navigator.of(context).maybePop(),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}
