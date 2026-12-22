class const ProfileErrors({
  final String? name,
  final String? phone,
  final String? email,
}) {
  bool get isEmpty => name == null && phone == null && email == null;
}

abstract final class ProfileValidation() {
  static const nameTooShort =
      'Saisissez votre nom complet (2 caractères minimum).';
  static const nameForbidden = 'Ce nom contient des caractères non autorisés.';
  static const phoneInvalid =
      'Numéro invalide (32 caractères maximum, chiffres et + uniquement).';
  static const emailInvalid = 'Saisissez une adresse e-mail valide.';

  static final RegExp _nameForbidden = RegExp(r'[<>\u0000-\u001f]');
  static final RegExp _phone = RegExp(r'^[+0-9 ().-]*$');
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static ProfileErrors check({
    required String name,
    required String phone,
    required String email,
  }) => ProfileErrors(
    name: _name(name),
    phone: _phoneError(phone),
    email: _emailError(email),
  );

  static String? _name(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 2) return nameTooShort;
    if (trimmed.length > 255 || _nameForbidden.hasMatch(trimmed)) {
      return nameForbidden;
    }
    return null;
  }

  static String? _phoneError(String value) =>
      value.trim().length > 32 || !_phone.hasMatch(value) ? phoneInvalid : null;

  static String? _emailError(String value) =>
      !_email.hasMatch(value.trim()) || value.length > 254
      ? emailInvalid
      : null;
}
