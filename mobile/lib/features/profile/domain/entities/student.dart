import 'package:equatable/equatable.dart';

/// Déclaration faite à l'inscription (`member_type`), sans droit associé.
enum MemberType {
  student('student', 'Étudiant'),
  teacher('teacher', 'Professeur');

  const MemberType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static MemberType fromApi(String? value) => values.firstWhere(
        (t) => t.apiValue == value,
        orElse: () => MemberType.student,
      );
}

/// Le profil du membre connecté (`GET /students/me`).
class Student extends Equatable {
  const Student({
    required this.xId,
    this.pseudo,
    this.firstname,
    this.lastname,
    this.email,
    this.phone,
    this.bio,
    this.institution,
    this.level,
    this.filiere,
    this.memberType = MemberType.student,
    this.reputation = 0,
    this.whatsappOptIn = false,
    this.totalXp = 0,
    this.levelNumber = 1,
    this.createdTime,
  });

  final String xId;
  final String? pseudo;
  final String? firstname;
  final String? lastname;
  final String? email;

  /// Numéro WhatsApp, chiffres au format international, jamais affiché aux
  /// autres membres.
  final String? phone;
  final String? bio;
  final String? institution;
  final String? level;
  final String? filiere;
  final MemberType memberType;
  final int reputation;

  /// « Recevoir les infos STOODENT sur WhatsApp ».
  final bool whatsappOptIn;

  /// Progression du labo virtuel (hors périmètre mobile, lue pour mémoire).
  final int totalXp;
  final int levelNumber;
  final DateTime? createdTime;

  /// Pseudo, sinon prénom et nom, sinon un libellé neutre.
  String get displayName {
    final p = pseudo?.trim() ?? '';
    if (p.isNotEmpty) return p;
    final name = fullName;
    return name.isNotEmpty ? name : 'Membre STOODENT';
  }

  String get fullName => [firstname, lastname]
      .map((part) => part?.trim() ?? '')
      .where((part) => part.isNotEmpty)
      .join(' ');

  Student copyWith({
    String? firstname,
    String? lastname,
    String? phone,
    String? bio,
    String? institution,
    String? level,
    String? filiere,
    bool? whatsappOptIn,
  }) {
    return Student(
      xId: xId,
      pseudo: pseudo,
      firstname: firstname ?? this.firstname,
      lastname: lastname ?? this.lastname,
      email: email,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      institution: institution ?? this.institution,
      level: level ?? this.level,
      filiere: filiere ?? this.filiere,
      memberType: memberType,
      reputation: reputation,
      whatsappOptIn: whatsappOptIn ?? this.whatsappOptIn,
      totalXp: totalXp,
      levelNumber: levelNumber,
      createdTime: createdTime,
    );
  }

  @override
  List<Object?> get props => [
        xId,
        pseudo,
        firstname,
        lastname,
        email,
        phone,
        bio,
        institution,
        level,
        filiere,
        memberType,
        reputation,
        whatsappOptIn,
        totalXp,
        levelNumber,
        createdTime,
      ];
}

/// Les champs modifiables du profil (`PATCH /students/me`).
class ProfileUpdate extends Equatable {
  const ProfileUpdate({
    this.firstname = '',
    this.lastname = '',
    this.bio = '',
    this.institution = '',
    this.level = '',
    this.filiere = '',
    this.whatsappOptIn = false,
  });

  final String firstname;
  final String lastname;
  final String bio;
  final String institution;
  final String level;
  final String filiere;
  final bool whatsappOptIn;

  // --- Bornes du serveur ---
  static const int nameMax = 100;
  static const int bioMax = 1000;
  static const int institutionMax = 200;
  static const int levelMax = 100;
  static const int filiereMin = 2;
  static const int filiereMax = 100;

  /// Première erreur de saisie, ou `null` si le profil est recevable.
  String? validate() {
    if (firstname.trim().length > nameMax) {
      return 'Le prénom fait au plus $nameMax caractères.';
    }
    if (lastname.trim().length > nameMax) {
      return 'Le nom fait au plus $nameMax caractères.';
    }
    if (bio.trim().length > bioMax) {
      return 'La bio fait au plus $bioMax caractères.';
    }
    if (institution.trim().length > institutionMax) {
      return 'Le nom de l’établissement fait au plus $institutionMax caractères.';
    }
    if (level.trim().length > levelMax) {
      return 'Le niveau fait au plus $levelMax caractères.';
    }
    final f = filiere.trim();
    if (f.isNotEmpty && f.length < filiereMin) return 'Filière trop courte.';
    if (f.length > filiereMax) {
      return 'La filière fait au plus $filiereMax caractères.';
    }
    return null;
  }

  @override
  List<Object?> get props =>
      [firstname, lastname, bio, institution, level, filiere, whatsappOptIn];
}
