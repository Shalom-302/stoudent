import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../data/datasources/auth_remote_data_source_mock.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';

/// Mot de passe oublié, en deux temps : le numéro (un code part sur
/// WhatsApp), puis le code et le nouveau mot de passe.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Numéro normalisé, une fois le code demandé.
  String? _phone;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    final phone = await _auth.forgotPassword(_phoneController.text);
    if (!mounted || phone == null) return;
    setState(() => _phone = phone);
  }

  Future<void> _reset() async {
    final phone = _phone;
    if (phone == null) return;
    FocusScope.of(context).unfocus();
    final done = await _auth.resetPassword(
      phone: phone,
      code: _codeController.text,
      newPassword: _passwordController.text,
    );
    if (!mounted || !done) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mot de passe changé. Connecte-toi avec le nouveau.'),
      ),
    );
    context.pop();
  }

  void _back() {
    _auth.clearError();
    setState(() => _phone = null);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final busy = state.isSubmitting;
    final phone = _phone;
    final secondary =
        textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);

    return PopScope(
      canPop: phone == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mot de passe oublié'),
          automaticallyImplyLeading: phone == null,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppLogo(size: 52)),
                const SizedBox(height: 20),
                if (phone == null) ...[
                  Text(
                    'Entre ton numéro WhatsApp : si un compte existe, tu '
                    'reçois un code pour choisir un nouveau mot de passe.',
                    textAlign: TextAlign.center,
                    style: secondary,
                  ),
                  const SizedBox(height: 24),
                  PhoneField(
                    controller: _phoneController,
                    enabled: !busy,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _auth.clearError(),
                    onSubmitted: (_) => _sendCode(),
                  ),
                ] else ...[
                  Text(
                    'Si un compte existe pour le ${formatPhone(phone)}, un '
                    'code à ${AppConstants.otpLength} chiffres vient de '
                    'partir sur WhatsApp.',
                    textAlign: TextAlign.center,
                    style: secondary,
                  ),
                  const DemoHint(
                    'Mode démonstration : saisis '
                    '${AuthRemoteDataSourceMock.demoCode}.',
                  ),
                  const SizedBox(height: 24),
                  OtpCodeField(
                    controller: _codeController,
                    enabled: !busy,
                    onChanged: (_) => _auth.clearError(),
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    controller: _passwordController,
                    label: 'Nouveau mot de passe',
                    isNew: true,
                    enabled: !busy,
                    helperText: '${AppConstants.passwordMinLength} caractères '
                        'au moins, en mélangeant lettres, chiffres ou '
                        'symboles.',
                    onChanged: (_) => _auth.clearError(),
                    onSubmitted: (_) => _reset(),
                  ),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  AuthErrorBanner(message: state.errorMessage!),
                ],
                const SizedBox(height: 18),
                AuthSubmitButton(
                  label: phone == null
                      ? 'Recevoir un code'
                      : 'Changer mon mot de passe',
                  busy: busy,
                  onPressed: phone == null ? _sendCode : _reset,
                ),
                if (phone != null)
                  TextButton(
                    onPressed: busy ? null : _back,
                    child: const Text('Modifier le numéro'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
