import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:stoudent/core/error/failures.dart';
import 'package:stoudent/features/profile/data/models/student_model.dart';
import 'package:stoudent/features/profile/domain/entities/password_policy.dart';
import 'package:stoudent/features/profile/domain/entities/student.dart';
import 'package:stoudent/features/profile/domain/repositories/profile_repository.dart';
import 'package:stoudent/features/profile/domain/usecases/profile_usecases.dart';

/// Dépôt factice : note ce qu'on lui envoie, répond toujours « oui ».
class _FakeRepository implements ProfileRepository {
  final List<String> calls = [];
  String? startedPhone;

  @override
  Future<Either<Failure, String>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    calls.add('changePassword');
    return const Right('new-token');
  }

  @override
  Future<Either<Failure, Unit>> startPhoneChange({
    required String password,
    required String phone,
  }) async {
    calls.add('startPhoneChange');
    startedPhone = phone;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  }) async {
    calls.add('confirmPhoneChange');
    return Right(phone);
  }

  @override
  Future<Either<Failure, Unit>> deleteAccount(String password) async {
    calls.add('deleteAccount');
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Student>> getMe() async =>
      const Right(Student(xId: 'student01'));

  @override
  Future<Either<Failure, Student>> updateMe(ProfileUpdate update) async {
    calls.add('updateMe');
    return const Right(Student(xId: 'student01'));
  }
}

void main() {
  group('Nouveau mot de passe : 10 caractères, deux types de caractères', () {
    test('trop court : refusé, même varié', () {
      expect(PasswordPolicy.validate('Abc12345!'), isNotNull); // 9
    });

    test('10 caractères d’un seul type : refusé', () {
      expect(PasswordPolicy.validate('abcdefghij'), isNotNull);
      expect(PasswordPolicy.validate('0123456789'), isNotNull);
      expect(PasswordPolicy.validate('ABCDEFGHIJ'), isNotNull);
    });

    test('10 caractères et deux types : accepté', () {
      expect(PasswordPolicy.validate('abcdefghi1'), isNull);
      expect(PasswordPolicy.validate('Abcdefghij'), isNull);
      expect(PasswordPolicy.validate('abcdefghi!'), isNull);
      expect(PasswordPolicy.validate('Stoodent2026'), isNull);
    });

    test('une espace compte comme un symbole (phrase de passe)', () {
      expect(PasswordPolicy.validate('mon petit chat'), isNull);
    });

    test('les lettres accentuées sont des lettres', () {
      expect(PasswordPolicy.characterTypes('éèàçùôî'), 1);
      expect(PasswordPolicy.characterTypes('Éé1!'), 4);
    });
  });

  group('Changer le mot de passe', () {
    test('un nouveau mot de passe trop faible n’atteint pas le serveur',
        () async {
      final repository = _FakeRepository();
      final result = await ChangePasswordUseCase(repository).call(
        const ChangePasswordParams(
          oldPassword: 'Stoodent2026',
          newPassword: 'abcdefghij',
        ),
      );
      expect(result.isLeft(), isTrue);
      expect(repository.calls, isEmpty);
    });

    test('le même mot de passe est refusé', () async {
      final repository = _FakeRepository();
      final result = await ChangePasswordUseCase(repository).call(
        const ChangePasswordParams(
          oldPassword: 'Stoodent2026',
          newPassword: 'Stoodent2026',
        ),
      );
      expect(result.isLeft(), isTrue);
      expect(repository.calls, isEmpty);
    });

    test('un mot de passe valide renvoie le nouveau jeton', () async {
      final repository = _FakeRepository();
      final result = await ChangePasswordUseCase(repository).call(
        const ChangePasswordParams(
          oldPassword: 'Stoodent2026',
          newPassword: 'Nouveau-2027',
        ),
      );
      expect(result, const Right<Failure, String>('new-token'));
    });
  });

  group('Changer de numéro, en deux étapes', () {
    test('étape 1 : le numéro est normalisé avant l’envoi', () async {
      final repository = _FakeRepository();
      final result = await StartPhoneChangeUseCase(repository).call(
        const StartPhoneChangeParams(
          password: 'Stoodent2026',
          phone: '07 88 01 62 04',
        ),
      );
      expect(result, const Right<Failure, String>('2250788016204'));
      expect(repository.startedPhone, '2250788016204');
    });

    test('étape 1 : numéro invalide ou mot de passe vide, aucun appel',
        () async {
      final repository = _FakeRepository();
      final useCase = StartPhoneChangeUseCase(repository);
      expect(
        (await useCase.call(
          const StartPhoneChangeParams(password: 'x', phone: '12'),
        ))
            .isLeft(),
        isTrue,
      );
      expect(
        (await useCase.call(
          const StartPhoneChangeParams(password: '', phone: '0788016204'),
        ))
            .isLeft(),
        isTrue,
      );
      expect(repository.calls, isEmpty);
    });

    test('étape 2 : le code fait 6 chiffres', () async {
      final repository = _FakeRepository();
      final useCase = ConfirmPhoneChangeUseCase(repository);
      expect(
        (await useCase.call(
          const ConfirmPhoneChangeParams(phone: '2250788016204', code: '123'),
        ))
            .isLeft(),
        isTrue,
      );
      expect(repository.calls, isEmpty);
      final ok = await useCase.call(
        const ConfirmPhoneChangeParams(phone: '2250788016204', code: '123456'),
      );
      expect(ok, const Right<Failure, String>('2250788016204'));
    });
  });

  test('supprimer le compte exige le mot de passe', () async {
    final repository = _FakeRepository();
    final useCase = DeleteAccountUseCase(repository);
    expect((await useCase.call('')).isLeft(), isTrue);
    expect(repository.calls, isEmpty);
    expect((await useCase.call('Stoodent2026')).isRight(), isTrue);
  });

  group('Modifier mon profil : bornes du serveur', () {
    test('filière de 2 caractères au moins, ou vide', () {
      expect(const ProfileUpdate(filiere: 'R').validate(), isNotNull);
      expect(const ProfileUpdate(filiere: 'TH').validate(), isNull);
      expect(const ProfileUpdate().validate(), isNull);
    });

    test('prénom et nom : 100 caractères au plus', () {
      expect(ProfileUpdate(firstname: 'a' * 101).validate(), isNotNull);
      expect(ProfileUpdate(lastname: 'a' * 100).validate(), isNull);
    });

    test('une filière vide n’est pas envoyée, le reste est nettoyé', () {
      final json = StudentModel.updateToJson(
        const ProfileUpdate(firstname: ' Awa ', level: 'BTS 2'),
      );
      expect(json.containsKey('filiere'), isFalse);
      expect(json['firstname'], 'Awa');
      expect(json['whatsapp_opt_in'], isFalse);
    });

    test('un profil invalide n’atteint pas le serveur', () async {
      final repository = _FakeRepository();
      final result = await UpdateMyProfileUseCase(repository)
          .call(const ProfileUpdate(filiere: 'R'));
      expect(result.isLeft(), isTrue);
      expect(repository.calls, isEmpty);
    });
  });

  test('lecture de /students/me', () {
    final student = StudentModel.fromJson({
      'x_id': 'student01',
      'pseudo': 'Awa',
      'firstname': null,
      'phone': '2250700000001',
      'filiere': 'RIT',
      'level': 'BTS 2',
      'member_type': 'teacher',
      'reputation': 85,
      'whatsapp_opt_in': true,
      'total_xp': 0,
      'level_number': 1,
      'created_time': '2026-01-15T14:30:00Z',
    });
    expect(student.displayName, 'Awa');
    expect(student.memberType, MemberType.teacher);
    expect(student.memberType.label, 'Professeur');
    expect(student.reputation, 85);
    expect(student.whatsappOptIn, isTrue);
  });
}
