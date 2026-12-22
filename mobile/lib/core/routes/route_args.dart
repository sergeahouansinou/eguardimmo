/// Argument d'une route ouvrant une ressource désignée par son UUID.
/// [tab] : onglet ouvert à l'arrivée, pour les fiches qui en ont.
class const ResourceArgs(final String id, {final int tab = 0}) {
  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  bool get isValid => _uuid.hasMatch(id);

  @override
  bool operator ==(Object other) => other is ResourceArgs && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ResourceArgs($id)';
}

/// Argument de la fiche d'une annonce : sa référence publique.
class const ListingArgs(final String ref) {
  static final RegExp _ref = RegExp(r'^[a-z2-9]{12}$');

  bool get isValid => _ref.hasMatch(ref);

  @override
  bool operator ==(Object other) => other is ListingArgs && other.ref == ref;

  @override
  int get hashCode => ref.hashCode;

  @override
  String toString() => 'ListingArgs($ref)';
}

/// Argument de la fiche d'une agence : sa référence publique.
class const AgencyArgs(final String ref) {
  static final RegExp _ref = RegExp(r'^[a-z2-9]{12}$');

  bool get isValid => _ref.hasMatch(ref);

  @override
  bool operator ==(Object other) => other is AgencyArgs && other.ref == ref;

  @override
  int get hashCode => ref.hashCode;

  @override
  String toString() => 'AgencyArgs($ref)';
}

/// Argument d'une fiche ouverte depuis une liste déjà chargée : l'élément
/// affiché est transmis tel quel, sans nouvelle requête. Pas de lien profond.
class const ItemArgs<T extends Object>(final T item) {
  @override
  bool operator ==(Object other) => other is ItemArgs<T> && other.item == item;

  @override
  int get hashCode => item.hashCode;
}

/// Argument des écrans qui annoncent un e-mail envoyé à une adresse.
class const EmailArgs(final String email) {
  @override
  bool operator ==(Object other) => other is EmailArgs && other.email == email;

  @override
  int get hashCode => email.hashCode;
}

/// Lien de réinitialisation reçu par e-mail : adresse et jeton à usage unique.
class const ResetPasswordArgs(final String email, final String token) {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _token = RegExp(r'^[A-Za-z0-9]{20,128}$');

  bool get isValid =>
      email.length <= 255 && _email.hasMatch(email) && _token.hasMatch(token);

  @override
  bool operator ==(Object other) =>
      other is ResetPasswordArgs &&
      other.email == email &&
      other.token == token;

  @override
  int get hashCode => Object.hash(email, token);

  @override
  String toString() => 'ResetPasswordArgs($email)';
}
