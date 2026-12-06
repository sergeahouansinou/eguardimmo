/// Seules les pages de paiement des prestataires déclarés dans PAYMENT_HOSTS
/// peuvent être ouvertes, même si l'API renvoie une autre adresse.
class const PaymentRedirectPolicy(final Set<String> hosts) {
  bool allows(Uri url) =>
      url.scheme == 'https' &&
      url.userInfo.isEmpty &&
      (!url.hasPort || url.port == 443) &&
      hosts.contains(url.host.toLowerCase());
}
