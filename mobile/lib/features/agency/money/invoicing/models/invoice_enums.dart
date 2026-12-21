import 'quantity.dart';

enum InvoiceKind(final String key, final String label) {
  invoice('invoice', 'Facture'),
  creditNote('credit_note', 'Avoir');

  static InvoiceKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () => throw FormatException('Nature de pièce inconnue : $value'),
  );
}

enum InvoiceStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  issued('issued', 'Émise'),
  partiallyPaid('partially_paid', 'Partiellement payée'),
  paid('paid', 'Payée'),
  cancelled('cancelled', 'Annulée'),
  discarded('discarded', 'Abandonnée');

  static InvoiceStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de pièce inconnu : $value'),
  );

  bool get isOpen => this == issued || this == partiallyPaid;

  bool get isEmitted => isOpen || this == paid || this == cancelled;

  bool get isCreditable => isOpen || this == paid;
}

/// État d'affichage calculé par le serveur (en retard, avoir…) : l'application
/// ne le recalcule jamais à partir des dates.
enum InvoiceState(final String key, final String label) {
  draft('draft', 'Brouillon'),
  sent('sent', 'Émise'),
  overdue('overdue', 'En retard'),
  paid('paid', 'Payée'),
  cancelled('cancelled', 'Annulée'),
  creditNote('credit_note', 'Avoir');

  static InvoiceState parse(String value) => values.firstWhere(
    (state) => state.key == value,
    orElse: () => throw FormatException('État de pièce inconnu : $value'),
  );
}

enum PaymentMethod(final String key, final String label) {
  transfer('transfer', 'Virement'),
  cheque('cheque', 'Chèque'),
  cash('cash', 'Espèces'),
  directDebit('direct_debit', 'Prélèvement'),
  ownerAccount('owner_account', 'Compte du mandant');

  static PaymentMethod parse(String value) => values.firstWhere(
    (method) => method.key == value,
    orElse: () => throw FormatException('Moyen de paiement inconnu : $value'),
  );

  static const manual = [transfer, cheque, cash, directDebit];
}

enum TaxCategory(final String key, final String label) {
  standard('S', 'TVA'),
  zeroRated('Z', 'TVA à taux zéro'),
  exempt('E', 'Exonéré de TVA'),
  reverseCharge('AE', 'Autoliquidation de la TVA'),
  outsideScope('O', 'Hors champ de la TVA');

  static TaxCategory parse(String value) => values.firstWhere(
    (category) => category.key == value,
    orElse: () => throw FormatException('Catégorie de TVA inconnue : $value'),
  );

  /// « TVA 20 % » pour le taux normal, le libellé de la catégorie sinon.
  String rateText(int ratePcm) =>
      this == standard ? 'TVA ${Milli.formatRate(ratePcm)} %' : label;
}
