import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/progress.dart';
import 'progress_remote_datasource.dart';

/// Implémentation SIMULÉE : progression et badges du [MockStore].
class ProgressMockDataSource implements ProgressRemoteDataSource {
  ProgressMockDataSource({AuthUser? Function()? sessionUser})
      : _sessionUser = sessionUser;

  /// Le membre de la session ouverte (voir `ProfileMockDataSource`).
  final AuthUser? Function()? _sessionUser;

  final MockStore _store = MockStore.instance;

  Future<void> _wait() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  AuthUser get _user {
    final user = _store.currentUser ?? _sessionUser?.call();
    if (user == null) throw const UnauthorizedException();
    return user;
  }

  @override
  Future<Progress> getProgress() async {
    await _wait();
    return _store.progress.progressOf(_user.id);
  }

  @override
  Future<List<Achievement>> getAchievements() async {
    await _wait();
    return _store.progress.achievementsOf(_user.id);
  }
}
