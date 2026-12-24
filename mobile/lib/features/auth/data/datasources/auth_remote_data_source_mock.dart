import '../../../../core/error/exceptions.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../domain/entities/auth_outcome.dart';
import '../models/user_model.dart';
import 'auth_remote_data_source.dart';

/// Implémentation SIMULÉE de [AuthRemoteDataSource] (aucun backend requis).
///
/// - Les comptes de démonstration se connectent avec [demoPassword].
/// - Une inscription passe par l'étape du code : n'importe quel code à
///   6 chiffres est accepté (l'écran suggère [demoCode]).
class AuthRemoteDataSourceMock implements AuthRemoteDataSource {
  static const demoCode = '123456';
  static const demoPassword = 'Stoodent2026';

  /// Comptes de démonstration : numéro à saisir → membre.
  static const demoAccounts = <UserModel>[
    UserModel(
      id: 1,
      xId: 'demo0000awa1',
      phone: '2250700000001',
      pseudo: 'Awa',
      filiere: 'RIT',
      level: 'BTS 2',
    ),
    UserModel(
      id: 2,
      xId: 'demo0000kone',
      phone: '2250700000002',
      pseudo: 'Prof. Koné',
      filiere: 'RIT',
      roles: ['teacher'],
    ),
  ];

  final MockStore _store = MockStore.instance;

  /// Comptes créés pendant la session, en attente du code : numéro → membre.
  static final Map<String, UserModel> _pending = {};
  static final Map<String, String> _passwords = {};

  SessionModel _open(UserModel user) {
    _store.currentUser = user;
    return SessionModel(accessToken: 'mock-access-token', user: user);
  }

  @override
  Future<AuthResultModel> login({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final demo = demoAccounts.where((u) => u.phone == identifier).firstOrNull;
    if (demo != null && password == demoPassword) {
      return AuthResultModel.session(_open(demo));
    }
    final created = _pending[identifier];
    if (created != null && _passwords[identifier] == password) {
      return AuthResultModel.otpRequired(identifier);
    }
    throw const UnauthorizedException(
      message: 'Numéro ou mot de passe incorrect.',
    );
  }

  @override
  Future<AuthResultModel> register(RegisterParams params) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (demoAccounts.any((u) => u.phone == params.phone)) {
      throw const ServerException(
        message: 'Ce numéro a déjà un compte. Connecte-toi.',
        statusCode: 400,
      );
    }
    _pending[params.phone] = UserModel(
      id: _store.nextId(),
      xId: 'demo${params.phone}',
      phone: params.phone,
      pseudo: params.pseudo.trim(),
      filiere: params.filiere.trim(),
      level: params.level,
    );
    _passwords[params.phone] = params.password;
    return AuthResultModel.otpRequired(params.phone);
  }

  @override
  Future<SessionModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final user = _pending[phone];
    if (user == null || !RegExp(r'^\d{6}$').hasMatch(code)) {
      throw const ServerException(
        message: 'Code incorrect. Vérifie le message reçu sur WhatsApp.',
        statusCode: 400,
      );
    }
    return _open(user);
  }

  @override
  Future<void> resendOtp(String phone) =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  @override
  Future<void> forgotPassword(String phone) =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  @override
  Future<void> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (_pending.containsKey(phone)) _passwords[phone] = newPassword;
  }

  @override
  Future<UserModel> getCurrentUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final user = _store.currentUser;
    // Après un redémarrage, le magasin en mémoire est vide : l'app garde
    // alors le membre enregistré sur l'appareil.
    if (user == null) throw const UnauthorizedException();
    return UserModel.fromEntity(user);
  }

  @override
  Future<void> logout() async {
    _store.currentUser = null;
  }
}
