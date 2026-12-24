/// Transfert de propriété en cours : l'invitation envoyée au futur titulaire.
class const PendingTransfer({
  required final String email,
  required final DateTime sentOn,
  required final DateTime expiresOn,
}) {}

/// Le transfert de propriété n'existe pas côté serveur : aucune route ne le
/// reçoit. Les actions restent offertes, mais aucune n'est faussement réussie.
abstract final class OwnershipTransferLimit() {
  static const send =
      'Le serveur ne gère pas encore le transfert de propriété : aucune invitation n’a été envoyée et l’agence garde son titulaire.';
  static const resend =
      'Le serveur ne gère pas encore le transfert de propriété : l’invitation n’a pas été renvoyée.';
  static const cancel =
      'Le serveur ne gère pas encore le transfert de propriété : le transfert n’a pas été annulé.';
}
