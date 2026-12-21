abstract final class AuthValidation() {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static const minName = 2;

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'L’adresse e-mail est requise.';
    return _email.hasMatch(trimmed) ? null : 'Adresse e-mail invalide.';
  }

  static String? password(String? value) =>
      (value == null || value.isEmpty) ? 'Le mot de passe est requis.' : null;

  static String? name(String? value) => (value?.trim().length ?? 0) < minName
      ? 'Saisissez votre nom et votre prénom.'
      : null;
}
