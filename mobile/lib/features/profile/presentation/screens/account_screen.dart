import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/mock/mock_profile.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/password_policy.dart';
import '../controllers/profile_controller.dart';

/// Écran « Compte » : mot de passe, numéro WhatsApp, suppression du compte.
/// Chaque changement redemande le mot de passe actuel.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(profileControllerProvider).valueOrNull?.phone ??
        ref.watch(authControllerProvider).user?.phone;
    return Scaffold(
      appBar: AppBar(title: const Text('Compte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const _PasswordCard(),
          const SizedBox(height: 14),
          _PhoneCard(phone: (phone ?? '').isEmpty ? null : phone),
          const SizedBox(height: 14),
          const _DeleteCard(),
        ],
      ),
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.description,
    required this.child,
    this.danger = false,
  });

  final String title;
  final String description;
  final Widget child;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: danger ? AppColors.error : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            description,
            style:
                textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.isNew = false,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final bool isNew;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      validator: widget.validator,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        helperMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Afficher' : 'Masquer',
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}

// --- Mot de passe ----------------------------------------------------------

class _PasswordCard extends ConsumerStatefulWidget {
  const _PasswordCard();

  @override
  ConsumerState<_PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends ConsumerState<_PasswordCard> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _pending = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _pending = true);
    final result =
        await ref.read(profileControllerProvider.notifier).changePassword(
              oldPassword: _current.text,
              newPassword: _next.text,
            );
    if (!mounted) return;
    setState(() => _pending = false);
    result.match(
      (failure) => _toast(context, failure.message),
      (_) {
        _current.clear();
        _next.clear();
        _confirm.clear();
        _toast(
          context,
          'Mot de passe changé. Tes autres appareils ont été déconnectés.',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Mot de passe',
      description: 'Changer de mot de passe déconnecte tes autres appareils.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PasswordField(
              controller: _current,
              label: 'Actuel',
              validator: (value) => (value ?? '').isEmpty
                  ? 'Saisis ton mot de passe actuel.'
                  : null,
            ),
            const SizedBox(height: 14),
            _PasswordField(
              controller: _next,
              label: 'Nouveau',
              isNew: true,
              validator: (value) => PasswordPolicy.validate(value ?? ''),
            ),
            const SizedBox(height: 6),
            Text(
              '${AppConstants.passwordMinLength} caractères au moins, avec '
              'deux types de caractères (lettres, chiffres, symboles…).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            _PasswordField(
              controller: _confirm,
              label: 'Confirmer',
              isNew: true,
              validator: (value) => value == _next.text
                  ? null
                  : 'Les mots de passe ne correspondent pas.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _pending ? null : _submit,
              child: Text(_pending ? 'Un instant…' : 'Changer le mot de passe'),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Numéro WhatsApp -------------------------------------------------------

class _PhoneCard extends ConsumerStatefulWidget {
  const _PhoneCard({required this.phone});

  /// Numéro actuel (`null` pour un ancien compte créé par e-mail).
  final String? phone;

  @override
  ConsumerState<_PhoneCard> createState() => _PhoneCardState();
}

class _PhoneCardState extends ConsumerState<_PhoneCard> {
  final _password = TextEditingController();
  final _newPhone = TextEditingController();
  final _code = TextEditingController();

  /// Numéro normalisé auquel le code a été envoyé (`null` : étape 1).
  String? _sentTo;
  bool _pending = false;

  @override
  void dispose() {
    _password.dispose();
    _newPhone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    setState(() => _pending = true);
    final result =
        await ref.read(profileControllerProvider.notifier).startPhoneChange(
              password: _password.text,
              phone: _newPhone.text,
            );
    if (!mounted) return;
    setState(() => _pending = false);
    result.match(
      (failure) => _toast(context, failure.message),
      (phone) {
        setState(() => _sentTo = phone);
        _toast(context, 'Un code a été envoyé sur WhatsApp au nouveau numéro.');
      },
    );
  }

  Future<void> _confirm() async {
    final phone = _sentTo;
    if (phone == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _pending = true);
    final result =
        await ref.read(profileControllerProvider.notifier).confirmPhoneChange(
              phone: phone,
              code: _code.text,
            );
    if (!mounted) return;
    setState(() => _pending = false);
    result.match(
      (failure) => _toast(context, failure.message),
      (_) {
        setState(() => _sentTo = null);
        _password.clear();
        _newPhone.clear();
        _code.clear();
        _toast(
          context,
          'Numéro changé. Utilise-le désormais pour te connecter.',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final current = widget.phone;
    final sentTo = _sentTo;

    return _Card(
      title: 'Numéro WhatsApp',
      description: current != null
          ? 'Numéro actuel : ${formatPhone(current)}. Il sert à te connecter '
              'et n’est jamais affiché.'
          : 'Aucun numéro : ajoutes-en un pour te connecter avec et pouvoir '
              'utiliser « Mot de passe oublié ».',
      child: sentTo == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _newPhone,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText:
                        current != null ? 'Nouveau numéro' : 'Numéro WhatsApp',
                    hintText: '07 88 01 62 04',
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                _PasswordField(
                  controller: _password,
                  label: 'Mot de passe actuel',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _pending ||
                          _password.text.isEmpty ||
                          _newPhone.text.trim().isEmpty
                      ? null
                      : _start,
                  child: Text(_pending ? 'Envoi…' : 'Recevoir un code'),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Code reçu sur WhatsApp au ${formatPhone(sentTo)}',
                  style: textTheme.bodyMedium,
                ),
                if (AppEnvironment.useMockData) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Mode démonstration : saisis ${MockProfile.demoCode}.',
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(AppConstants.otpLength),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: AppTheme.display(size: 22).copyWith(letterSpacing: 8),
                  decoration: const InputDecoration(hintText: '······'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    TextButton(
                      onPressed: _pending
                          ? null
                          : () => setState(() {
                                _sentTo = null;
                                _code.clear();
                              }),
                      child: const Text('Annuler'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: _pending ||
                                _code.text.length < AppConstants.otpLength
                            ? null
                            : _confirm,
                        child: Text(
                          _pending ? 'Un instant…' : 'Confirmer le numéro',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

// --- Suppression du compte -------------------------------------------------

class _DeleteCard extends ConsumerStatefulWidget {
  const _DeleteCard();

  @override
  ConsumerState<_DeleteCard> createState() => _DeleteCardState();
}

class _DeleteCardState extends ConsumerState<_DeleteCard> {
  final _password = TextEditingController();
  bool _open = false;
  bool _sure = false;
  bool _pending = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    FocusScope.of(context).unfocus();
    setState(() => _pending = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final result = await ref
        .read(profileControllerProvider.notifier)
        .deleteAccount(_password.text);
    result.match(
      (failure) {
        if (!mounted) return;
        setState(() => _pending = false);
        _toast(context, failure.message);
      },
      (_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Ton compte a été supprimé.')),
        );
        // Cet écran a été ouvert par-dessus les onglets : il part de
        // lui-même vers l'accueil public.
        router.go(AppRoutes.welcome);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Card(
      danger: true,
      title: 'Supprimer mon compte',
      description:
          'Ton numéro, ton pseudo et tes informations sont effacés. Tes '
          'questions et réponses restent, sous « Membre supprimé ».',
      child: !_open
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () => setState(() => _open = true),
              child: const Text('Supprimer mon compte…'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PasswordField(
                  controller: _password,
                  label: 'Mot de passe',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  value: _sure,
                  onChanged: (value) => setState(() => _sure = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.error,
                  title: Text(
                    'Je comprends que c’est définitif.',
                    style: textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton(
                      onPressed: _pending
                          ? null
                          : () => setState(() {
                                _open = false;
                                _sure = false;
                                _password.clear();
                              }),
                      child: const Text('Annuler'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                        ),
                        onPressed: _pending || !_sure || _password.text.isEmpty
                            ? null
                            : _delete,
                        child: Text(
                          _pending
                              ? 'Suppression…'
                              : 'Supprimer définitivement',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
