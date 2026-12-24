import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/auth_outcome.dart';
import '../models/user_model.dart';

/// Source de données DISTANTE : tout ce qui parle au backend FastAPI.
abstract interface class AuthRemoteDataSource {
  /// [identifier] : numéro normalisé ou e-mail.
  Future<AuthResultModel> login({
    required String identifier,
    required String password,
  });

  Future<AuthResultModel> register(RegisterParams params);

  Future<SessionModel> verifyOtp({required String phone, required String code});

  Future<void> resendOtp(String phone);

  Future<void> forgotPassword(String phone);

  Future<void> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  });

  /// `/auth/me` complété par la filière et le niveau de `/students/me`.
  Future<UserModel> getCurrentUser();

  Future<void> logout();
}

/// Implémentation RÉELLE. L'enveloppe `{"code", "msg", "data"}` est déjà
/// retirée par l'intercepteur Dio : `response.data` contient `data`. Le
/// cookie de rafraîchissement est enregistré par l'`AuthInterceptor`.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  /// Préfixe du message d'une connexion refusée parce que le numéro n'a
  /// pas encore été vérifié (`auth_service.OTP_REQUIRED_PREFIX`).
  static const otpRequiredPrefix = 'OTP_REQUIRED';

  SessionModel _session(dynamic data) {
    if (data is! Map) {
      throw const ServerException(
        message: 'Réponse inattendue du serveur. Réessaie.',
      );
    }
    final token = (data['access_token'] ?? '').toString();
    if (token.isEmpty) {
      throw const ServerException(
        message: 'Connexion impossible pour le moment. Réessaie.',
      );
    }
    final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SessionModel(accessToken: token, user: UserModel.fromJson(user));
  }

  @override
  Future<AuthResultModel> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.login,
        data: {'identifier': identifier, 'password': password},
      );
      return AuthResultModel.session(_session(response.data));
    } on DioException catch (e) {
      final message = envelopeMessage(e.response?.data) ?? '';
      if (message.startsWith(otpRequiredPrefix)) {
        if (identifier.contains('@')) {
          throw const ServerException(
            message: 'Compte non vérifié. Connecte-toi avec ton numéro '
                'WhatsApp pour recevoir le code.',
          );
        }
        return AuthResultModel.otpRequired(identifier);
      }
      throw mapDioError(e);
    }
  }

  @override
  Future<AuthResultModel> register(RegisterParams params) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.register,
        data: {
          'phone': params.phone,
          'pseudo': params.pseudo.trim(),
          'password': params.password,
          'filiere': params.filiere.trim(),
          if ((params.institution ?? '').trim().isNotEmpty)
            'institution': params.institution!.trim(),
          if ((params.level ?? '').trim().isNotEmpty)
            'level': params.level!.trim(),
          'member_type': params.isTeacher ? 'teacher' : 'student',
          'whatsapp_opt_in': params.whatsappOptIn,
        },
      );
      final data = response.data;
      if (data is Map && data['otp_required'] == true) {
        final phone = (data['phone'] ?? '').toString();
        return AuthResultModel.otpRequired(
          phone.isEmpty ? params.phone : phone,
        );
      }
      return AuthResultModel.session(_session(data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<SessionModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.verifyOtp,
        data: {'phone': phone, 'code': code},
      );
      return _session(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> resendOtp(String phone) =>
      _post(ApiEndpoints.resendOtp, {'phone': phone});

  @override
  Future<void> forgotPassword(String phone) =>
      _post(ApiEndpoints.forgotPassword, {'phone': phone});

  @override
  Future<void> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) =>
      _post(
        ApiEndpoints.resetPassword,
        {'phone': phone, 'code': code, 'new_password': newPassword},
      );

  Future<void> _post(String path, Map<String, dynamic> data) async {
    try {
      await _dio.post(path, data: data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<UserModel> getCurrentUser() async {
    try {
      final me = await _dio.get(ApiEndpoints.currentUser);
      Map<String, dynamic>? student;
      try {
        final profile = await _dio.get(ApiEndpoints.studentMe);
        if (profile.data is Map) {
          student = (profile.data as Map).cast<String, dynamic>();
        }
      } on DioException {
        // Le profil étudiant est un complément : sans lui, on garde l'identité.
      }
      return UserModel.fromJson(
        (me.data as Map).cast<String, dynamic>(),
        student: student,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> logout() => _post(ApiEndpoints.logout, const {});
}
