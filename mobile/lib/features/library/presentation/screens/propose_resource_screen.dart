import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../shared/widgets/filiere_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/library.dart';
import '../providers/library_providers.dart';

/// Écran « Proposer un document » : le LIEN d'un document public, publié
/// après validation d'un administrateur.
class ProposeResourceScreen extends ConsumerStatefulWidget {
  const ProposeResourceScreen({
    super.key,
    this.initialFiliere,
    this.initialSubject,
    this.initialKind,
  });

  final String? initialFiliere;
  final String? initialSubject;
  final ResourceKind? initialKind;

  @override
  ConsumerState<ProposeResourceScreen> createState() =>
      _ProposeResourceScreenState();
}

class _ProposeResourceScreenState extends ConsumerState<ProposeResourceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _url = TextEditingController();
  final _filiere = TextEditingController();
  final _subject = TextEditingController();
  final _chapter = TextEditingController();
  final _year = TextEditingController();
  final _source = TextEditingController();
  final _author = TextEditingController();
  final _description = TextEditingController();

  late ResourceKind _kind;
  bool _submitting = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind ?? ResourceKind.sujet;
    _subject.text = widget.initialSubject ?? '';
    // Préremplie avec la filière d'où l'on vient, sinon celle du membre.
    _filiere.text = widget.initialFiliere ??
        ref.read(authControllerProvider).user?.filiere ??
        '';
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _url,
      _filiere,
      _subject,
      _chapter,
      _year,
      _source,
      _author,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final draft = ResourceDraft(
      title: _title.text,
      url: _url.text,
      filiere: _filiere.text,
      kind: _kind,
      subject: _subject.text,
      chapter: _chapter.text,
      sessionYear: int.tryParse(_year.text.trim()),
      source: _source.text,
      originalAuthor: _author.text,
      description: _description.text,
    );
    final result = await ref.read(proposeResourceUseCaseProvider).call(draft);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      result.match(
        (failure) => _error = failure.message,
        (_) => _sent = true,
      );
    });
  }

  String? _max(String? value, int max, String label) {
    if ((value?.trim().length ?? 0) > max) {
      return '$label : $max caractères au plus.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (_sent) {
      return Scaffold(
        appBar: AppBar(title: const Text('Proposer un document')),
        body: Center(
          child: EmptyState(
            icon: Icons.check_rounded,
            title: 'Merci !',
            message:
                'Ta proposition est envoyée. Le document sera visible après '
                'validation : il apparaîtra dès qu’un admin l’aura vérifié.',
            actionLabel: 'Retour à la bibliothèque',
            onAction: () => context.pop(),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Proposer un document')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.pendingBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                'Partage le LIEN vers un document public (pas de fichier) et '
                'cite d’où il vient. Un admin le vérifie avant publication : '
                'ta fiche sera visible après validation.',
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.pendingFg),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              maxLength: ResourceDraft.titleMax,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Titre',
                hintText: 'Sujet de maths générales',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.length < ResourceDraft.titleMin) {
                  return 'Au moins ${ResourceDraft.titleMin} caractères.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Lien',
                hintText: 'https://…',
                prefixIcon: Icon(Icons.link_rounded),
              ),
              validator: (value) => ResourceDraft.isHttpUrl(value ?? '')
                  ? null
                  : 'Colle un lien qui commence par http:// ou https://.',
            ),
            const SizedBox(height: 16),
            FiliereField(
              controller: _filiere,
              helperText: 'Ou « Tronc commun » pour un document commun à '
                  'toutes les filières.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subject,
              maxLength: ResourceDraft.subjectMax,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Matière',
                hintText: 'Comptabilité générale',
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            Text('Type', style: textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final kind in ResourceKind.values)
                  ChoiceChip(
                    label: Text(kind.label),
                    selected: _kind == kind,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color:
                          _kind == kind ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: _kind == kind ? AppColors.surface : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _year,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Session (année)',
                hintText: '2025',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final year = int.tryParse(text);
                if (year == null ||
                    year < ResourceDraft.yearMin ||
                    year > ResourceDraft.yearMax) {
                  return 'Une année entre ${ResourceDraft.yearMin} et '
                      '${ResourceDraft.yearMax}.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _chapter,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Chapitre (facultatif)',
              ),
              validator: (value) =>
                  _max(value, ResourceDraft.chapterMax, 'Chapitre'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _source,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Source (site ou organisme)',
                hintText: 'fomesoutra.com',
              ),
              validator: (value) =>
                  _max(value, ResourceDraft.sourceMax, 'Source'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _author,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Auteur, si connu'),
              validator: (value) =>
                  _max(value, ResourceDraft.originalAuthorMax, 'Auteur'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLength: ResourceDraft.descriptionMax,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Pourquoi c’est utile (facultatif)',
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Envoi…' : 'Proposer'),
            ),
          ],
        ),
      ),
    );
  }
}
