import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/student.dart';
import '../models/student_model.dart';

/// Contrat de la source de données distante du profil et du compte.
abstract interface class ProfileRemoteDataSource {
  Future<Student> getMe();

  Future<Student> updateMe(ProfileUpdate update);

  /// Renvoie le nouveau jeton d'accès.
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  Future<void> startPhoneChange({
    required String password,
    required String phone,
  });

  /// Renvoie le numéro enregistré.
  Future<String> confirmPhoneChange({
    required String phone,
    required String code,
  });

  Future<void> deleteAccount(String password);
}

/// Implémentation réelle (API de STOODENT).
class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<Student> getMe() async {
    try {
      final response = await _dio.get(ApiEndpoints.studentMe);
      return StudentModel.fromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Student> updateMe(ProfileUpdate update) async {
    try {
      final response = await _dio.patch(
        ApiEndpoints.studentMe,
        data: StudentModel.updateToJson(update),
      );
      return StudentModel.fromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<String> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.changePassword,
        data: {'old_password': oldPassword, 'new_password': newPassword},
      );
      final data = response.data;
      final token = data is Map ? data['access_token'] : null;
      if (token is! String || token.isEmpty) {
        throw const ServerException(
          message: 'Mot de passe changé. Reconnecte-toi pour continuer.',
        );
      }
      return token;
    } on DioException catch (e) {
      throw _wrongPassword(e);
    }
  }

  @override
  Future<void> startPhoneChange({
    required String password,
    required String phone,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.phoneChangeStart,
        data: {'password': password, 'phone': phone},
      );
    } on DioException catch (e) {
      throw _wrongPassword(e);
    }
  }

  @override
  Future<String> confirmPhoneChange({
    required String phone,
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.phoneChangeConfirm,
        data: {'phone': phone, 'code': code},
      );
      final data = response.data;
      final saved = data is Map ? data['phone'] : null;
      return saved is String && saved.isNotEmpty ? saved : phone;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> deleteAccount(String password) async {
    try {
      await _dio.post(
        ApiEndpoints.deleteAccount,
        data: {'password': password},
      );
    } on DioException catch (e) {
      throw _wrongPassword(e);
    }
  }

  /// Sur ces routes, un refus garde le message du serveur (« mot de passe
  /// incorrect ») : ce n'est pas une fin de session.
  Exception _wrongPassword(DioException e) {
    final mapped = mapDioError(e);
    if (mapped is UnauthorizedException) {
      return ServerException(message: mapped.message, statusCode: 401);
    }
    return mapped;
  }
}
