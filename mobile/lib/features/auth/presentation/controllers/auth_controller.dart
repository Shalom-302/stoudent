import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/auth_outcome.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../providers/auth_providers.dart';
import 'auth_state.dart';

/// Contrôleur de l'authentification : seul point d'entrée des écrans.
///
/// Il expose l'état de session ([AuthState]) et les gestes du tunnel :
/// connexion, inscription, code WhatsApp, mot de passe oublié.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // La couche réseau signale ici qu'une session ne peut plus être
    // prolongée : on bascule vers l'écran de connexion.
    ref.listen<int>(sessionExpiredSignalProvider, (_, __) {
      if (state.status == AuthStatus.authenticated) {
        state = const AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: 'Ta session a expiré. Reconnecte-toi.',
        );
      }
    });

    // Au démarrage, on tente de restaurer une éventuelle session sauvegardée.
    _loadSession();
    return const AuthState();
  }

  Future<void> _loadSession() async {
    final result =
        await ref.read(getCurrentUserUseCaseProvider).call(const NoParams());
    state = result.match(
      (failure) => state.copyWith(status: AuthStatus.unauthenticated),
      (user) => user != null
          ? state.copyWith(status: AuthStatus.authenticated, user: user)
          : state.copyWith(status: AuthStatus.unauthenticated),
    );
    // Le membre en cache peut dater : on le relit en arrière-plan.
    if (state.status == AuthStatus.authenticated) refreshUser();
  }

  void _begin() => state = state.copyWith(isSubmitting: true, clearError: true);

  void _fail(Failure failure) => state = state.copyWith(
        isSubmitting: false,
        errorMessage: failure.message,
      );

  /// Applique l'issue d'une connexion ou d'une inscription : session
  /// ouverte, ou étape du code.
  void _apply(Either<Failure, AuthOutcome> result) {
    result.match(_fail, (outcome) {
      final user = outcome.user;
      state = user != null
          ? state.copyWith(
              isSubmitting: false,
              status: AuthStatus.authenticated,
              user: user,
              clearPendingPhone: true,
            )
          : state.copyWith(
              isSubmitting: false,
              pendingPhone: outcome.pendingPhone,
            );
    });
  }

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    _begin();
    _apply(
      await ref
          .read(loginUseCaseProvider)
          .call(LoginParams(identifier: identifier, password: password)),
    );
  }

  Future<void> register(RegisterParams params) async {
    _begin();
    _apply(await ref.read(registerUseCaseProvider).call(params));
  }

  /// Vérifie le code du numéro en attente. Vrai si la session est ouverte.
  Future<bool> verifyOtp(String code) async {
    final phone = state.pendingPhone;
    if (phone == null) return false;
    _begin();
    final result = await ref
        .read(verifyOtpUseCaseProvider)
        .call(OtpParams(phone: phone, code: code));
    result.match(
      _fail,
      (user) => state = state.copyWith(
        isSubmitting: false,
        status: AuthStatus.authenticated,
        user: user,
        clearPendingPhone: true,
      ),
    );
    return result.isRight();
  }

  /// Redemande un code pour le numéro en attente. Vrai si la demande part.
  Future<bool> resendOtp() async {
    final phone = state.pendingPhone;
    if (phone == null) return false;
    _begin();
    final result = await ref.read(resendOtpUseCaseProvider).call(phone);
    result.match(_fail, (_) => state = state.copyWith(isSubmitting: false));
    return result.isRight();
  }

  /// Quitte l'étape du code (retour au formulaire).
  void cancelOtp() {
    state = state.copyWith(clearPendingPhone: true, clearError: true);
  }

  /// Demande un code de réinitialisation. Renvoie le numéro normalisé, ou
  /// `null` en cas d'échec (le message est dans l'état).
  Future<String?> forgotPassword(String phone) async {
    _begin();
    final result = await ref.read(forgotPasswordUseCaseProvider).call(phone);
    return result.match(
      (failure) {
        _fail(failure);
        return null;
      },
      (normalized) {
        state = state.copyWith(isSubmitting: false);
        return normalized;
      },
    );
  }

  Future<bool> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) async {
    _begin();
    final result = await ref.read(resetPasswordUseCaseProvider).call(
          ResetPasswordParams(
            phone: phone,
            code: code,
            newPassword: newPassword,
          ),
        );
    result.match(_fail, (_) => state = state.copyWith(isSubmitting: false));
    return result.isRight();
  }

  /// Relit le membre sur le serveur (rôles, filière, numéro). Silencieux
  /// en cas d'échec réseau.
  Future<void> refreshUser() async {
    final result =
        await ref.read(refreshUserUseCaseProvider).call(const NoParams());
    result.match((_) {}, (user) {
      if (state.status == AuthStatus.authenticated) {
        state = state.copyWith(user: user);
      }
    });
  }

  /// Enregistre le jeton reçu après un changement de mot de passe (les
  /// autres appareils sont déconnectés, celui-ci garde sa session).
  Future<void> replaceAccessToken(String token) async {
    if (token.isEmpty) return;
    await ref.read(replaceAccessTokenUseCaseProvider).call(token);
  }

  void clearError() {
    if (state.errorMessage != null) state = state.copyWith(clearError: true);
  }

  Future<void> logout() async {
    await ref.read(logoutUseCaseProvider).call(const NoParams());
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
