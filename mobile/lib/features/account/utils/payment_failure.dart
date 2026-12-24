abstract final class PaymentFailure() {
  static const _messages = {
    'insufficient_funds': 'Provision insuffisante sur le compte débité.',
    'card_declined': 'La carte a été refusée par la banque.',
    'generic_decline': 'Le paiement a été refusé par la banque.',
    'expired_card': 'La carte utilisée est expirée.',
    'incorrect_cvc': 'Le cryptogramme de la carte est incorrect.',
    'processing_error': 'Le prestataire n’a pas pu traiter le paiement.',
    'authentication_required': 'L’authentification de la banque est requise.',
    'authentication_failed': 'L’authentification de la banque a échoué.',
    'account_closed': 'Le compte à débiter est clos.',
    'debit_not_authorized': 'Le prélèvement n’a pas été autorisé.',
  };

  /// Message de l'échec ; un code que l'application ne connaît pas donne le
  /// message général, jamais le code technique.
  static String message(String code) =>
      _messages[code] ?? 'Le paiement n’a pas pu aboutir.';
}
