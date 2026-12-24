class const PasswordErrors({
  final String? current,
  final String? next,
  final String? confirmation,
  final String? same,
}) {
  bool get isEmpty =>
      current == null && next == null && confirmation == null && same == null;
}

/// Règles de la maquette 44, alignées sur le serveur (6 caractères minimum,
/// 255 au plus) ; le serveur revalide tout.
abstract final class PasswordValidation() {
  static const minLength = 6;
  static const maxLength = 255;

  static PasswordErrors check({
    required bool requireCurrent,
    required String current,
    required String next,
    required String confirmation,
  }) => PasswordErrors(
    current: requireCurrent && current.isEmpty
        ? 'Saisissez votre mot de passe actuel.'
        : null,
    next: next.runes.length < minLength || next.runes.length > maxLength
        ? 'Saisissez au moins $minLength caractères.'
        : null,
    confirmation: confirmation != next
        ? 'Les deux mots de passe ne correspondent pas.'
        : null,
    same: requireCurrent && current.isNotEmpty && current == next
        ? 'Le nouveau mot de passe doit être différent de l’actuel.'
        : null,
  );
}
