import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/library.dart';
import '../models/library_models.dart';

/// Contrat de la source de données distante de la bibliothèque.
abstract interface class LibraryRemoteDataSource {
  Future<ProgrammeOverview> getOverview();

  Future<ProgrammeFiliere> getFiliere(String code);

  Future<ResourcePage> getResources(
    ResourceQuery query, {
    required int page,
    required int size,
  });

  Future<OpenedResource> openResource(String xId);

  Future<void> proposeResource(ResourceDraft draft);

  /// Renvoie `hidden` : la fiche est-elle masquée aussitôt ?
  Future<bool> reportResource({
    required String xId,
    required ReportReason reason,
    String? details,
  });
}

/// Implémentation réelle (API de STOODENT).
class LibraryRemoteDataSourceImpl implements LibraryRemoteDataSource {
  LibraryRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<ProgrammeOverview> getOverview() async {
    try {
      final response = await _dio.get(ApiEndpoints.libraryProgramme);
      return ProgrammeOverviewModel.fromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<ProgrammeFiliere> getFiliere(String code) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.libraryProgramme,
        queryParameters: {'filiere': code},
      );
      return ProgrammeFiliereModel.fromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<ResourcePage> getResources(
    ResourceQuery query, {
    required int page,
    required int size,
  }) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.resources,
        queryParameters:
            ResourceModel.queryToJson(query, page: page, size: size),
      );
      return ResourceModel.pageFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<OpenedResource> openResource(String xId) async {
    try {
      final response = await _dio.post(ApiEndpoints.openResource(xId));
      return ResourceModel.openedFromJson(response.data, fallbackUrl: '');
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> proposeResource(ResourceDraft draft) async {
    try {
      await _dio.post(
        ApiEndpoints.resources,
        data: ResourceModel.draftToJson(draft),
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<bool> reportResource({
    required String xId,
    required ReportReason reason,
    String? details,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.reports,
        data: {
          'target_type': 'resource',
          'target_x_id': xId,
          'reason': reason.apiValue,
          if (details != null && details.trim().isNotEmpty)
            'details': details.trim(),
        },
      );
      final data = response.data;
      return data is Map && data['hidden'] == true;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
