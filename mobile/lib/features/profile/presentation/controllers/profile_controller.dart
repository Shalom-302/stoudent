import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/student.dart';
import '../../domain/usecases/profile_usecases.dart';
import '../providers/profile_providers.dart';

/// Contrôleur du profil du membre connecté (`/students/me`) et des actions
/// sur son compte. Repart de zéro quand le compte connecté change.
class ProfileController extends AsyncNotifier<Student> {
  @override
  Future<Student> build() async {
    final userId =
        ref.watch(authControllerProvider.select((s) => s.user?.id));
    // Session fermée (déconnexion, compte supprimé) : aucun appel.
    if (userId == null) throw const AuthFailure();
    return _fetch();
  }

  Future<Student> _fetch() async {
    final result =
        await ref.read(getMyProfileUseCaseProvider).call(const NoParams());
    return result.match((failure) => throw failure, (student) => student);
  }

  Future<void> refresh() async {
    final next = await AsyncValue.guard(_fetch);
    // Un rafraîchissement raté ne chasse pas le profil déjà affiché.
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  /// Enregistre le profil, puis fait relire le membre connecté : sa filière
  /// et son niveau servent partout (fil, bibliothèque, labo).
  Future<Either<Failure, Student>> updateProfile(ProfileUpdate update) async {
    final result = await ref.read(updateMyProfileUseCaseProvider).call(update);
    if (result.isRight()) {
      result.match((_) {}, (student) => state = AsyncData(student));
      await ref.read(authControllerProvider.notifier).refreshUser();
    }
    return result;
  }

  /// Change le mot de passe et enregistre le nouveau jeton : cet appareil
  /// reste connecté, les autres sont déconnectés.
  Future<Either<Failure, Unit>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final result = await ref.read(changePasswordUseCaseProvider).call(
          ChangePasswordParams(
            oldPassword: oldPassword,
            newPassword: newPassword,
          ),
        );
    if (result.isRight()) {
      final token = result.getOrElse((_) => '');
      await ref.read(authControllerProvider.notifier).replaceAccessToken(token);
    }
    return result.map((_) => unit);
  }

  /// Étape 1 du changement de numéro. Renvoie le numéro normalisé auquel le
  /// code a été envoyé.
  Future<Either<Failure, String>> startPhoneChange({
    required String password,
    required String phone,
  }) {
    return ref.read(startPhoneChangeUseCaseProvider).call(
          StartPhoneChangeParams(password: password, phone: phone),
        );
  }

  /// Étape 2 : le numéro est changé, le membre connecté et le profil sont
  /// relus.
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  }) async {
    final result = await ref.read(confirmPhoneChangeUseCaseProvider).call(
          ConfirmPhoneChangeParams(phone: phone, code: code),
        );
    if (result.isRight()) {
      await ref.read(authControllerProvider.notifier).refreshUser();
      await refresh();
    }
    return result;
  }

  /// Supprime le compte, puis ferme la session.
  Future<Either<Failure, Unit>> deleteAccount(String password) async {
    final result = await ref.read(deleteAccountUseCaseProvider).call(password);
    if (result.isRight()) {
      await ref.read(authControllerProvider.notifier).logout();
    }
    return result;
  }
}

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, Student>(ProfileController.new);
