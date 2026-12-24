import '../../../../core/utils/api_date.dart';
import '../../domain/entities/student.dart';

/// Lecture et écriture JSON du profil.
class StudentModel {
  const StudentModel._();

  static String? _text(dynamic value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }

  static int _int(dynamic value, [int fallback = 0]) =>
      value is num ? value.toInt() : fallback;

  static Student fromJson(dynamic json) {
    final data =
        json is Map ? json.cast<String, dynamic>() : <String, dynamic>{};
    return Student(
      xId: '${data['x_id'] ?? ''}',
      pseudo: _text(data['pseudo']),
      firstname: _text(data['firstname']),
      lastname: _text(data['lastname']),
      email: _text(data['email']),
      phone: _text(data['phone']),
      bio: _text(data['bio']),
      institution: _text(data['institution']),
      level: _text(data['level']),
      filiere: _text(data['filiere']),
      memberType: MemberType.fromApi(_text(data['member_type'])),
      reputation: _int(data['reputation']),
      whatsappOptIn: data['whatsapp_opt_in'] == true,
      totalXp: _int(data['total_xp']),
      levelNumber: _int(data['level_number'], 1),
      createdTime: parseApiDate(data['created_time']),
    );
  }

  /// Corps de `PATCH /students/me`. Une filière vide n'est pas envoyée (le
  /// serveur exige 2 caractères au moins).
  static Map<String, dynamic> updateToJson(ProfileUpdate update) {
    return {
      'firstname': update.firstname.trim(),
      'lastname': update.lastname.trim(),
      'bio': update.bio.trim(),
      'institution': update.institution.trim(),
      'level': update.level.trim(),
      if (update.filiere.trim().isNotEmpty) 'filiere': update.filiere.trim(),
      'whatsapp_opt_in': update.whatsappOptIn,
    };
  }
}
