enum AuthLanguage(final String code, final String label) {
  fr('fr', 'Français'),
  en('en', 'English');

  static AuthLanguage fromCode(String? code) => values.firstWhere(
    (language) => language.code == code,
    orElse: () => AuthLanguage.fr,
  );
}
