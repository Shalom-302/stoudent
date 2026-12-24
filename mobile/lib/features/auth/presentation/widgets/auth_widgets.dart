import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/phone.dart';
import '../../data/datasources/auth_remote_data_source_mock.dart';
import '../controllers/auth_controller.dart';
import 'auth_form_field.dart';

/// Bandeau d'erreur des écrans d'authentification.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 20, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bouton principal d'un formulaire, avec indicateur pendant l'envoi.
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}

/// Champ mot de passe avec bouton « afficher ».
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Mot de passe',
    this.helperText,
    this.isNew = false,
    this.enabled = true,
    this.textInputAction = TextInputAction.done,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;

  /// Nouveau mot de passe (inscription, réinitialisation) : change l'aide
  /// au remplissage automatique.
  final bool isNew;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      inputFormatters: [LengthLimitingTextInputFormatter(128)],
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        helperMaxLines: 2,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          tooltip: _hidden ? 'Afficher' : 'Masquer',
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}

/// Champ numéro WhatsApp.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.label = 'Numéro WhatsApp',
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return AuthFormField(
      controller: controller,
      label: label,
      hintText: '07 00 00 00 00',
      helperText: 'Côte d\'Ivoire (+225) par défaut. Depuis l\'étranger, '
          'commence par l\'indicatif : +33, +1…',
      icon: Icons.phone_outlined,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ().-]')),
        LengthLimitingTextInputFormatter(25),
      ],
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}

/// Champ du code à 6 chiffres reçu sur WhatsApp.
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.autofocus = true,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// Appelé dès que les 6 chiffres sont saisis.
  final VoidCallback? onCompleted;

  @override
  Widget build(BuildContext context) {
    return AuthFormField(
      controller: controller,
      label: 'Code reçu',
      hintText: '• • • • • •',
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(AppConstants.otpLength),
      ],
      autofocus: autofocus,
      enabled: enabled,
      textAlign: TextAlign.center,
      style: AppTheme.display(size: 24).copyWith(letterSpacing: 8),
      onChanged: (value) {
        onChanged?.call(value);
        if (value.length == AppConstants.otpLength) onCompleted?.call();
      },
      onSubmitted: (_) => onCompleted?.call(),
    );
  }
}

/// Rappel affiché seulement en mode démonstration.
class DemoHint extends StatelessWidget {
  const DemoHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (!AppEnvironment.useMockData) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: AppColors.infoFg),
      ),
    );
  }
}

/// Étape « code WhatsApp » qui termine une connexion ou une inscription :
/// saisie du code du numéro en attente, renvoi après un délai, retour.
class OtpStep extends ConsumerStatefulWidget {
  const OtpStep({super.key, required this.phone});

  /// Numéro normalisé auquel le code a été envoyé.
  final String phone;

  @override
  ConsumerState<OtpStep> createState() => _OtpStepState();
}

class _OtpStepState extends ConsumerState<OtpStep> {
  final _codeController = TextEditingController();
  int _resendIn = AppConstants.otpResendSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = AppConstants.otpResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _resendIn -= 1);
      if (_resendIn <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    // La saisie du 6e chiffre et la touche « Valider » peuvent déclencher
    // deux appels ; un seul doit partir.
    if (ref.read(authControllerProvider).isSubmitting) return;
    FocusScope.of(context).unfocus();
    await _auth.verifyOtp(_codeController.text);
  }

  Future<void> _resend() async {
    final sent = await _auth.resendOtp();
    if (!mounted || !sent) return;
    _codeController.clear();
    _startCountdown();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nouveau code envoyé sur WhatsApp.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final busy = state.isSubmitting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Vérifie ton numéro',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Saisis le code à ${AppConstants.otpLength} chiffres reçu sur '
          'WhatsApp au ${formatPhone(widget.phone)}.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const DemoHint(
          'Mode démonstration : saisis ${AuthRemoteDataSourceMock.demoCode}.',
        ),
        const SizedBox(height: 24),
        OtpCodeField(
          controller: _codeController,
          enabled: !busy,
          onChanged: (_) => _auth.clearError(),
          onCompleted: _verify,
        ),
        if (state.errorMessage != null) ...[
          const SizedBox(height: 14),
          AuthErrorBanner(message: state.errorMessage!),
        ],
        const SizedBox(height: 18),
        AuthSubmitButton(
          label: 'Valider le code',
          busy: busy,
          onPressed: _verify,
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: busy || _resendIn > 0 ? null : _resend,
          child: Text(
            _resendIn > 0
                ? 'Renvoyer le code dans $_resendIn s'
                : 'Renvoyer le code',
          ),
        ),
        TextButton(
          onPressed: busy ? null : _auth.cancelOtp,
          child: const Text('Revenir en arrière'),
        ),
      ],
    );
  }
}
