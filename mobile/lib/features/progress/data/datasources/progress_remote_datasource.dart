import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/progress.dart';
import '../models/progress_models.dart';

abstract interface class ProgressRemoteDataSource {
  /// `GET /students/me/progress`.
  Future<Progress> getProgress();

  /// `GET /students/me/achievements`.
  Future<List<Achievement>> getAchievements();
}

class ProgressRemoteDataSourceImpl implements ProgressRemoteDataSource {
  ProgressRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<Progress> getProgress() async {
    try {
      final response = await _dio.get(ApiEndpoints.studentProgress);
      return ProgressModel.fromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<Achievement>> getAchievements() async {
    try {
      final response = await _dio.get(ApiEndpoints.studentAchievements);
      return ProgressModel.achievementsFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
