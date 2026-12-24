import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/filiere_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/student.dart';
import '../controllers/profile_controller.dart';

/// Écran « Modifier mon profil ».
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: profile.when(
        loading: () => const LoadingSpinner(),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.read(profileControllerProvider.notifier).refresh(),
        ),
        // La clé garde le formulaire (et la saisie en cours) quand le profil
        // est relu en arrière-plan.
        data: (student) => _EditForm(key: ValueKey(student.xId), student: student),
      ),
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({super.key, required this.student});

  final Student student;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstname;
  late final TextEditingController _lastname;
  late final TextEditingController _filiere;
  late final TextEditingController _institution;
  late final TextEditingController _level;
  late final TextEditingController _bio;
  late bool _whatsappOptIn;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _firstname = TextEditingController(text: s.firstname ?? '');
    _lastname = TextEditingController(text: s.lastname ?? '');
    _filiere = TextEditingController(text: s.filiere ?? '');
    _institution = TextEditingController(text: s.institution ?? '');
    _level = TextEditingController(text: s.level ?? '');
    _bio = TextEditingController(text: s.bio ?? '');
    _whatsappOptIn = s.whatsappOptIn;
  }

  @override
  void dispose() {
    for (final c in [_firstname, _lastname, _filiere, _institution, _level, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLevel() async {
    final level = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final level in AppConstants.levels)
            ListTile(
              dense: true,
              title: Text(level),
              onTap: () => Navigator.of(context).pop(level),
            ),
        ],
      ),
    );
    if (level != null) _level.text = level;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result =
        await ref.read(profileControllerProvider.notifier).updateProfile(
              ProfileUpdate(
                firstname: _firstname.text,
                lastname: _lastname.text,
                bio: _bio.text,
                institution: _institution.text,
                level: _level.text,
                filiere: _filiere.text,
                whatsappOptIn: _whatsappOptIn,
              ),
            );
    if (!mounted) return;
    result.match(
      (failure) => setState(() {
        _saving = false;
        _error = failure.message;
      }),
      (_) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
        context.pop();
      },
    );
  }

  String? Function(String?) _max(int max) => (value) =>
      (value?.trim().length ?? 0) > max ? '$max caractères au plus.' : null;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            'Ta filière et ton niveau apparaissent à côté de ton pseudo. Ils '
            'choisissent aussi ce que tu vois en premier : les questions et '
            'documents de ta filière.',
            style:
                textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _firstname,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Prénom'),
            validator: _max(ProfileUpdate.nameMax),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _lastname,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Nom'),
            validator: _max(ProfileUpdate.nameMax),
          ),
          const SizedBox(height: 16),
          FiliereField(controller: _filiere, required: false),
          const SizedBox(height: 16),
          TextFormField(
            controller: _institution,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Établissement',
              hintText: 'Nom de ton établissement',
              prefixIcon: Icon(Icons.apartment_outlined),
            ),
            validator: _max(ProfileUpdate.institutionMax),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _level,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Niveau d’études',
              hintText: 'BTS 1, Licence 2, Master 1, Prépa…',
              prefixIcon: const Icon(Icons.stairs_outlined),
              suffixIcon: IconButton(
                icon: const Icon(Icons.list_rounded),
                tooltip: 'Choisir dans la liste',
                onPressed: _pickLevel,
              ),
            ),
            validator: _max(ProfileUpdate.levelMax),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: SwitchListTile(
              value: _whatsappOptIn,
              onChanged: (value) => setState(() => _whatsappOptIn = value),
              title: Text(
                'Recevoir les infos STOODENT sur WhatsApp',
                style:
                    textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Un message quand quelqu’un répond à ta question (une fois '
                'par question), et les dates d’examens. Ton numéro n’est '
                'jamais affiché ni partagé. Tu peux décocher à tout moment.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _bio,
            maxLength: ProfileUpdate.bioMax,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Bio',
              hintText: 'Quelques mots sur toi.',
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
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }
}
