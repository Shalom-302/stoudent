import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/filiere_field.dart';
import '../../domain/entities/auth_outcome.dart';
import '../controllers/auth_controller.dart';
import '../controllers/auth_state.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_widgets.dart';

/// Inscription : numéro WhatsApp, pseudo public, filière (obligatoire),
/// niveau et établissement (facultatifs), puis code reçu sur WhatsApp.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _phoneController = TextEditingController();
  final _pseudoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _filiereController = TextEditingController();
  final _institutionController = TextEditingController();
  String? _level;
  bool _isTeacher = false;
  bool _whatsappOptIn = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _pseudoController.dispose();
    _passwordController.dispose();
    _filiereController.dispose();
    _institutionController.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    await _auth.register(
      RegisterParams(
        phone: _phoneController.text,
        pseudo: _pseudoController.text,
        password: _passwordController.text,
        filiere: _filiereController.text,
        institution: _institutionController.text,
        level: _level,
        isTeacher: _isTeacher,
        whatsappOptIn: _whatsappOptIn,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated) context.go(AppRoutes.home);
    });

    final state = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final busy = state.isSubmitting;
    final pendingPhone = state.pendingPhone;

    return PopScope(
      canPop: pendingPhone == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _auth.cancelOtp();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Créer mon compte'),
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
                      'Rejoins l\'entraide',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ton numéro WhatsApp est ton identifiant : il n\'est '
                      'jamais affiché. Les autres voient ton pseudo.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    PhoneField(
                      controller: _phoneController,
                      enabled: !busy,
                      onChanged: (_) => _auth.clearError(),
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      controller: _pseudoController,
                      label: 'Pseudo public',
                      hintText: 'Ex. awa.k',
                      helperText: '3 à 30 caractères : lettres, chiffres, '
                          '« . », « _ » et « - ».',
                      icon: Icons.alternate_email_rounded,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newUsername],
                      inputFormatters: [LengthLimitingTextInputFormatter(30)],
                      enabled: !busy,
                      onChanged: (_) => _auth.clearError(),
                    ),
                    const SizedBox(height: 14),
                    FiliereField(
                      controller: _filiereController,
                      enabled: !busy,
                      helperText: 'BTS : choisis dans la liste. Université, '
                          'prépa, école : écris la tienne.',
                      onChanged: (_) => _auth.clearError(),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _level,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Niveau (facultatif)',
                        prefixIcon: Icon(Icons.stairs_outlined),
                      ),
                      items: [
                        for (final level in AppConstants.levels)
                          DropdownMenuItem(value: level, child: Text(level)),
                      ],
                      onChanged:
                          busy ? null : (value) => setState(() => _level = value),
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      controller: _institutionController,
                      label: 'Établissement (facultatif)',
                      icon: Icons.apartment_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [LengthLimitingTextInputFormatter(200)],
                      enabled: !busy,
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _passwordController,
                      isNew: true,
                      enabled: !busy,
                      helperText: '${AppConstants.passwordMinLength} '
                          'caractères au moins, en mélangeant lettres, '
                          'chiffres ou symboles.',
                      onChanged: (_) => _auth.clearError(),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Étudiant')),
                        ButtonSegment(value: true, label: Text('Professeur')),
                      ],
                      selected: {_isTeacher},
                      onSelectionChanged: busy
                          ? null
                          : (value) =>
                              setState(() => _isTeacher = value.first),
                    ),
                    if (_isTeacher)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Le badge « professeur vérifié » est attribué par '
                          'l\'équipe après vérification.',
                          style: textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      value: _whatsappOptIn,
                      onChanged: busy
                          ? null
                          : (value) =>
                              setState(() => _whatsappOptIn = value ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Recevoir les infos STOODENT sur WhatsApp',
                      ),
                      subtitle: const Text(
                        'Nouveaux sujets, réponses à tes questions. '
                        'Modifiable à tout moment dans ton profil.',
                      ),
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      AuthErrorBanner(message: state.errorMessage!),
                    ],
                    const SizedBox(height: 14),
                    AuthSubmitButton(
                      label: 'Créer mon compte',
                      busy: busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              _auth.clearError();
                              context.pushReplacement(AppRoutes.login);
                            },
                      child: const Text('Déjà un compte ? Se connecter'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
