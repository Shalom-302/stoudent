import '../../../../core/constants/app_constants.dart';

/// Règle du serveur pour un nouveau mot de passe : au moins
/// [AppConstants.passwordMinLength] caractères, et au moins deux types de
/// caractères parmi minuscules, majuscules, chiffres et symboles.
///
/// La longueur fait l'essentiel du travail ; la règle des types reste douce
/// pour encourager une longue phrase plutôt que « Password1! ».
class PasswordPolicy {
  const PasswordPolicy._();

  static final RegExp _lower = RegExp(r'\p{Ll}', unicode: true);
  static final RegExp _upper = RegExp(r'\p{Lu}', unicode: true);
  static final RegExp _digit = RegExp(r'\p{Nd}', unicode: true);
  static final RegExp _symbol = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  /// Nombre de types de caractères présents (0 à 4).
  static int characterTypes(String password) {
    return [_lower, _upper, _digit, _symbol]
        .where((type) => type.hasMatch(password))
        .length;
  }

  /// Message d'erreur, ou `null` si le mot de passe est accepté.
  static String? validate(String password) {
    if (password.length < AppConstants.passwordMinLength) {
      return 'Au moins ${AppConstants.passwordMinLength} caractères.';
    }
    if (characterTypes(password) < 2) {
      return 'Mélange au moins deux types de caractères (minuscules, '
          'majuscules, chiffres, symboles).';
    }
    return null;
  }
}
