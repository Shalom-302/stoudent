import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/app_notification.dart';
import '../models/notification_model.dart';

/// Contrat de la source de données distante des notifications.
abstract interface class NotificationRemoteDataSource {
  Future<NotificationFeed> getNotifications();

  /// [xIds] vide = tout marquer comme lu.
  Future<void> markRead(List<String> xIds);
}

/// Implémentation réelle (API de STOODENT).
class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  NotificationRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<NotificationFeed> getNotifications() async {
    try {
      final response = await _dio.get(ApiEndpoints.notifications);
      return NotificationModel.feedFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> markRead(List<String> xIds) async {
    try {
      await _dio.post(ApiEndpoints.notificationsRead, data: {'x_ids': xIds});
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
