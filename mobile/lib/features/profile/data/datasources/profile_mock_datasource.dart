import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_profile.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/student.dart';
import 'profile_remote_datasource.dart';

/// Implémentation SIMULÉE : profil, mot de passe et numéro vivent dans le
/// [MockStore], et le membre connecté simulé est tenu à jour (filière,
/// niveau, numéro) pour que le reste de l'application suive.
class ProfileMockDataSource implements ProfileRemoteDataSource {
  ProfileMockDataSource({AuthUser? Function()? sessionUser})
      : _sessionUser = sessionUser;

  /// Le membre de la session ouverte. Après un redémarrage, le magasin en
  /// mémoire est vide alors que la session, elle, vient de l'appareil.
  final AuthUser? Function()? _sessionUser;

  final MockStore _store = MockStore.instance;

  Future<void> _wait([int ms = 400]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  AuthUser get _user {
    final user = _store.currentUser ?? _sessionUser?.call();
    if (user == null) throw const UnauthorizedException();
    _store.currentUser ??= user;
    return user;
  }

  void _requirePassword(AuthUser user, String password) {
    if (!_store.profile.checkPassword(user, password)) {
      throw const ServerException(
        message: 'Mot de passe actuel incorrect.',
        statusCode: 403,
      );
    }
  }

  @override
  Future<Student> getMe() async {
    await _wait(300);
    return _store.profile.studentOf(_user);
  }

  @override
  Future<Student> updateMe(ProfileUpdate update) async {
    await _wait();
    final user = _user;
    final filiere = update.filiere.trim();
    final updated = _store.profile.studentOf(user).copyWith(
          firstname: update.firstname.trim(),
          lastname: update.lastname.trim(),
          bio: update.bio.trim(),
          institution: update.institution.trim(),
          level: update.level.trim(),
          filiere: filiere.isEmpty ? null : filiere,
          whatsappOptIn: update.whatsappOptIn,
        );
    _store.profile.saveStudent(user, updated);
    _store.currentUser = user.copyWith(
      fullName: updated.fullName,
      filiere: updated.filiere,
      level: updated.level,
    );
    return updated;
  }

  @override
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _wait(500);
    final user = _user;
    _requirePassword(user, oldPassword);
    if (oldPassword == newPassword) {
      throw const ServerException(
        message: 'Le nouveau mot de passe doit être différent de l’ancien.',
        statusCode: 403,
      );
    }
    _store.profile.setPassword(user, newPassword);
    return 'mock-access-token';
  }

  @override
  Future<void> startPhoneChange({
    required String password,
    required String phone,
  }) async {
    await _wait(500);
    final user = _user;
    _requirePassword(user, password);
    if (phone == user.phone) {
      throw const ServerException(
        message: 'C’est déjà votre numéro.',
        statusCode: 403,
      );
    }
    if (_store.profile.phoneTaken(user, phone)) {
      throw const ServerException(
        message: 'Ce numéro est déjà utilisé par un autre compte.',
        statusCode: 403,
      );
    }
    _store.profile.pendingPhones[user.id] = phone;
  }

  @override
  Future<String> confirmPhoneChange({
    required String phone,
    required String code,
  }) async {
    await _wait(500);
    final user = _user;
    if (_store.profile.pendingPhones[user.id] != phone) {
      throw const ServerException(
        message: 'Demandez d’abord un code pour ce numéro.',
        statusCode: 403,
      );
    }
    if (code != MockProfile.demoCode) {
      throw const ServerException(
        message: 'Code incorrect. Vérifie le message reçu sur WhatsApp.',
        statusCode: 400,
      );
    }
    _store.profile.pendingPhones.remove(user.id);
    _store.profile.saveStudent(
      user,
      _store.profile.studentOf(user).copyWith(phone: phone),
    );
    _store.currentUser = user.copyWith(phone: phone);
    return phone;
  }

  @override
  Future<void> deleteAccount(String password) async {
    await _wait(600);
    final user = _user;
    _requirePassword(user, password);
    _store.profile.deleted.add(user.id);
  }
}
