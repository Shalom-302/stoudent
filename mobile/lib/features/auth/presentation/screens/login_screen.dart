import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../data/datasources/auth_remote_data_source_mock.dart';
import '../controllers/auth_controller.dart';
import '../controllers/auth_state.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_widgets.dart';

/// Connexion : numéro WhatsApp (ou e-mail d'un ancien compte) et mot de
/// passe. Si le numéro n'a jamais été vérifié, l'étape du code s'affiche.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    await _auth.login(
      identifier: _identifierController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Session ouverte : on quitte l'écran nous-mêmes. Il a été ouvert par
    // `push`, et la redirection du routeur ne retire pas une page empilée.
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated) context.go(AppRoutes.home);
    });

    final state = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final busy = state.isSubmitting;
    final pendingPhone = state.pendingPhone;

    return PopScope(
      // Le bouton retour du téléphone ramène du code au formulaire.
      canPop: pendingPhone == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _auth.cancelOtp();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Connexion'),
          automaticallyImplyLeading: pendingPhone == null,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 52)),
                  const SizedBox(height: 20),
                  if (pendingPhone != null)
                    OtpStep(phone: pendingPhone)
                  else ...[
                    Text(
                      'Content de te revoir',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Connecte-toi avec ton numéro WhatsApp et ton mot de '
                      'passe.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    AuthFormField(
                      controller: _identifierController,
                      label: 'Numéro WhatsApp',
                      hintText: '07 00 00 00 00',
                      helperText: 'Ou l\'e-mail d\'un ancien compte.',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.telephoneNumber,
                      ],
                      inputFormatters: [LengthLimitingTextInputFormatter(200)],
                      enabled: !busy,
                      onChanged: (_) => _auth.clearError(),
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _passwordController,
                      enabled: !busy,
                      onChanged: (_) => _auth.clearError(),
                      onSubmitted: (_) => _submit(),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                _auth.clearError();
                                context.push(AppRoutes.forgotPassword);
                              },
                        child: const Text('Mot de passe oublié ?'),
                      ),
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 6),
                      AuthErrorBanner(message: state.errorMessage!),
                    ],
                    const SizedBox(height: 14),
                    AuthSubmitButton(
                      label: 'Se connecter',
                      busy: busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              _auth.clearError();
                              context.pushReplacement(AppRoutes.register);
                            },
                      child: const Text('Pas encore de compte ? S\'inscrire'),
                    ),
                    if (AppEnvironment.useMockData) _demoAccounts(textTheme),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Comptes d'essai, affichés uniquement en mode démonstration.
  Widget _demoAccounts(TextTheme textTheme) {
    final style = textTheme.bodySmall?.copyWith(color: AppColors.infoFg);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mode démonstration : comptes d\'essai',
            style: textTheme.labelLarge?.copyWith(color: AppColors.infoFg),
          ),
          const SizedBox(height: 6),
          for (final account in AuthRemoteDataSourceMock.demoAccounts)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${account.displayName} (${account.roleLabel}) : '
                    '${account.phone.substring(3)}',
                    style: style,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _identifierController.text = account.phone.substring(3);
                    _passwordController.text =
                        AuthRemoteDataSourceMock.demoPassword;
                    _auth.clearError();
                  },
                  child: const Text('Utiliser'),
                ),
              ],
            ),
          Text(
            'Mot de passe : ${AuthRemoteDataSourceMock.demoPassword}',
            style: style,
          ),
        ],
      ),
    );
  }
}
