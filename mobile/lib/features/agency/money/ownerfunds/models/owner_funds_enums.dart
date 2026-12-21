import '../../../../../core/widgets/status_pill.dart';

T _byKey<T>(Iterable<T> values, String Function(T) keyOf, String key) {
  for (final value in values) {
    if (keyOf(value) == key) return value;
  }
  throw FormatException('Valeur « $key » inconnue');
}

enum BatchStatus(final String key, final String label, final PillTone tone) {
  draft('draft', 'Brouillon', PillTone.neutral),
  validated('validated', 'Validé', PillTone.info),
  executed('executed', 'Exécuté', PillTone.success),
  cancelled('cancelled', 'Annulé', PillTone.neutral);

  static BatchStatus parse(String key) => _byKey(values, (v) => v.key, key);
}

enum ItemStatus(final String key, final String label, final PillTone tone) {
  included('included', 'Inclus', PillTone.info),
  excluded('excluded', 'Exclu', PillTone.warning),
  pending('pending', 'Virement à exécuter', PillTone.info),
  paid('paid', 'Reversé', PillTone.success),
  failed('failed', 'Échec du virement', PillTone.danger),
  returned('returned', 'Retour bancaire', PillTone.danger);

  static ItemStatus parse(String key) => _byKey(values, (v) => v.key, key);

  bool get isSettled => this == paid || this == returned || this == failed;
}

enum ExclusionReason(final String key, final String label) {
  noPayoutAccount('no_payout_account', 'Aucun compte de paiement valide'),
  accountRecentlyChanged(
    'account_recently_changed',
    'Compte de paiement modifié récemment',
  ),
  negativeBalance('negative_balance', 'Solde négatif'),
  activeHold('active_hold', 'Retenue active'),
  belowMinimum('below_minimum', 'Sous le minimum de reversement'),
  beforePayoutDay('before_payout_day', 'Avant le jour de reversement'),
  trustFundsGap('trust_funds_gap', 'Écart de cantonnement'),
  stale('stale', 'Compte modifié depuis le brouillon'),
  invoicePdfUnavailable(
    'invoice_pdf_unavailable',
    'Facture d’honoraires indisponible',
  ),
  invoiceNotIssuable(
    'invoice_not_issuable',
    'Facture d’honoraires non émissible',
  ),
  nothingToPay('nothing_to_pay', 'Rien à reverser'),
  manual('manual', 'Exclu à la main');

  static ExclusionReason parse(String key) => _byKey(values, (v) => v.key, key);

  static ExclusionReason? parseOrNull(String? key) =>
      key == null ? null : parse(key);
}

enum HoldKind(final String key, final String label) {
  full('full', 'Blocage total'),
  reserve('reserve', 'Réserve');

  static HoldKind parse(String key) => _byKey(values, (v) => v.key, key);
}

enum HoldReason(final String key, final String label) {
  dispute('dispute', 'Litige'),
  mandateEnding('mandate_ending', 'Fin de mandat'),
  worksReserve('works_reserve', 'Réserve pour travaux'),
  succession('succession', 'Succession'),
  accountChangeContested(
    'account_change_contested',
    'Changement de compte contesté',
  ),
  other('other', 'Autre motif');

  static HoldReason parse(String key) => _byKey(values, (v) => v.key, key);

  static List<HoldReason> get placeable => [
    for (final reason in values)
      if (reason != accountChangeContested) reason,
  ];
}

enum RequestStatus(final String key, final String label, final PillTone tone) {
  awaitingCode('awaiting_code', 'Code e-mail attendu', PillTone.neutral),
  pending('pending', 'À valider', PillTone.warning),
  approved('approved', 'Approuvée', PillTone.success),
  rejected('rejected', 'Refusée', PillTone.danger),
  withdrawn('withdrawn', 'Retirée', PillTone.neutral),
  expired('expired', 'Expirée', PillTone.neutral);

  static RequestStatus parse(String key) => _byKey(values, (v) => v.key, key);
}

enum DepositStatus(final String key, final String label, final PillTone tone) {
  pending('pending', 'À confirmer', PillTone.warning),
  confirmed('confirmed', 'Confirmé', PillTone.success);

  static DepositStatus parse(String key) => _byKey(values, (v) => v.key, key);
}

enum TransferDirection(final String key, final String label) {
  withdrawFees('withdraw_fees', 'Prélèvement d’honoraires'),
  deposit('deposit', 'Apport sur fonds propres');

  static TransferDirection parse(String key) =>
      _byKey(values, (v) => v.key, key);
}

enum FeeKind(final String key, final String label) {
  percentage('percentage', 'Pourcentage'),
  flat('flat', 'Forfait');

  static FeeKind parse(String key) => _byKey(values, (v) => v.key, key);
}

enum FeeBase(final String key, final String label) {
  rent('rent', 'Loyer hors charges'),
  rentAndCharges('rent_and_charges', 'Loyer et charges');

  static FeeBase parse(String key) => _byKey(values, (v) => v.key, key);

  static FeeBase? parseOrNull(String? key) => key == null ? null : parse(key);
}

enum FeeTaxMode(final String key, final String label) {
  exclTax('excl_tax', 'Hors taxes'),
  inclTax('incl_tax', 'Toutes taxes comprises');

  static FeeTaxMode parse(String key) => _byKey(values, (v) => v.key, key);
}

enum PayoutState(final String key, final String label, final PillTone tone) {
  toPay('to_pay', 'À reverser', PillTone.info),
  inBatch('in_batch', 'Dans un lot', PillTone.info),
  pending('pending', 'Virement en cours', PillTone.warning),
  blocked('blocked', 'Bloqué', PillTone.danger),
  nothingDue('nothing_due', 'Rien à reverser', PillTone.neutral);

  static PayoutState parse(String key) => _byKey(values, (v) => v.key, key);
}

enum BlockedReason(final String key, final String label) {
  activeHold('active_hold', 'Retenue active'),
  negativeBalance('negative_balance', 'Solde négatif'),
  noPayoutAccount('no_payout_account', 'Aucun compte de paiement valide');

  static BlockedReason? parseOrNull(String? key) =>
      key == null ? null : _byKey<BlockedReason>(values, (v) => v.key, key);
}
