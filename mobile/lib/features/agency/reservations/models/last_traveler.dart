class const LastTraveler({
  required final String firstName,
  required final String lastName,
  required final String email,
  required final String phone,
  required final int guests,
}) {}

/// Dernier voyageur saisi pendant cette session, gardé en mémoire vive
/// seulement : l'API n'expose ni nom de famille ni e-mail des voyageurs.
abstract final class LastTravelerMemory() {
  static String? _organization;
  static LastTraveler? _value;

  static LastTraveler? of(String organization) =>
      _organization == organization ? _value : null;

  static void remember(String organization, LastTraveler traveler) {
    _organization = organization;
    _value = traveler;
  }

  static void forget() {
    _organization = null;
    _value = null;
  }
}
