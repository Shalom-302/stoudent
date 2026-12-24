import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

/// Implémentation du dépôt du profil : délègue à la *datasource* et
/// convertit les exceptions en `Failure`.
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Either<Failure, Student>> getMe() {
    return guardRepository(_remote.getMe);
  }

  @override
  Future<Either<Failure, Student>> updateMe(ProfileUpdate update) {
    return guardRepository(() => _remote.updateMe(update));
  }

  @override
  Future<Either<Failure, String>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    return guardRepository(
      () => _remote.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> startPhoneChange({
    required String password,
    required String phone,
  }) {
    return guardRepository(() async {
      await _remote.startPhoneChange(password: password, phone: phone);
      return unit;
    });
  }

  @override
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  }) {
    return guardRepository(
      () => _remote.confirmPhoneChange(phone: phone, code: code),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteAccount(String password) {
    return guardRepository(() async {
      await _remote.deleteAccount(password);
      return unit;
    });
  }
}
