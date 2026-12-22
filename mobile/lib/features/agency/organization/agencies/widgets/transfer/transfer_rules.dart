/// Contrôles locaux de la planche 180 ; le mot de passe n'est vérifié que
/// par le serveur.
abstract final class TransferRules() {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String normalize(String email) => email.trim().toLowerCase();

  static String? email(String value, {required String ownEmail}) {
    final mail = normalize(value);
    if (!_email.hasMatch(mail)) return 'Adresse e-mail invalide.';
    if (mail == normalize(ownEmail)) {
      return 'Vous ne pouvez pas vous transférer la propriété à vous-même.';
    }
    return null;
  }

  static String? agencyName(String value, {required String agencyName}) =>
      value.trim().toLowerCase() == agencyName.trim().toLowerCase()
      ? null
      : 'Le nom saisi ne correspond pas à celui de l’agence.';

  static String? password(String value) =>
      value.isEmpty ? 'Champ requis' : null;
}
