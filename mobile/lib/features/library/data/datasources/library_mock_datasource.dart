import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../domain/entities/library.dart';
import 'library_remote_datasource.dart';

/// Implémentation SIMULÉE : lit et alimente la bibliothèque du [MockStore].
class LibraryMockDataSource implements LibraryRemoteDataSource {
  final MockStore _store = MockStore.instance;

  Future<void> _wait([int ms = 300]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  @override
  Future<ProgrammeOverview> getOverview() async {
    await _wait();
    return _store.library.overview();
  }

  @override
  Future<ProgrammeFiliere> getFiliere(String code) async {
    await _wait();
    final filiere = _store.library.filiere(code);
    if (filiere == null) {
      throw ServerException(
        message: 'Filière « $code » introuvable dans le programme officiel.',
        statusCode: 404,
      );
    }
    return filiere;
  }

  @override
  Future<ResourcePage> getResources(
    ResourceQuery query, {
    required int page,
    required int size,
  }) async {
    await _wait();
    return _store.library.search(query, page: page, size: size);
  }

  @override
  Future<OpenedResource> openResource(String xId) async {
    await _wait(150);
    final opened = _store.library.open(xId);
    if (opened == null) {
      throw const ServerException(
        message: 'Ce document n’est plus disponible.',
        statusCode: 404,
      );
    }
    return opened;
  }

  @override
  Future<void> proposeResource(ResourceDraft draft) async {
    await _wait(500);
    _store.library.propose(draft);
  }

  @override
  Future<bool> reportResource({
    required String xId,
    required ReportReason reason,
    String? details,
  }) async {
    await _wait(400);
    if (!_store.library.report(xId, reason, details)) {
      throw const ServerException(
        message: 'Tu as déjà signalé ce document.',
        statusCode: 409,
      );
    }
    return false;
  }
}
