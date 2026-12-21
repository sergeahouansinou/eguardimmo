class const PasswordRule({
  required final String label,
  required final bool met,
}) {}

abstract final class PasswordRules() {
  static const minLength = 12;

  static List<PasswordRule> check(String value) => [
    PasswordRule(
      label: '$minLength caractères minimum',
      met: value.runes.length >= minLength,
    ),
    PasswordRule(
      label: 'Majuscule et minuscule',
      met:
          RegExp(r'\p{Ll}', unicode: true).hasMatch(value) &&
          RegExp(r'\p{Lu}', unicode: true).hasMatch(value),
    ),
    PasswordRule(
      label: 'Un chiffre',
      met: RegExp(r'\p{N}', unicode: true).hasMatch(value),
    ),
    PasswordRule(
      label: 'Un symbole (! ? - _)',
      met: RegExp(r'[\p{Z}\p{S}\p{P}]', unicode: true).hasMatch(value),
    ),
  ];

  static bool allMet(String value) => check(value).every((rule) => rule.met);
}
