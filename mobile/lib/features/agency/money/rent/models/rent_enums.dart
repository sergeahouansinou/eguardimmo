import '../../../../../core/widgets/status_pill.dart';

enum InstallmentStatus(
  final String key,
  final String label,
  final PillTone tone,
) {
  upcoming('upcoming', 'À venir', PillTone.neutral),
  issued('issued', 'Impayée', PillTone.warning),
  partiallyPaid('partially_paid', 'Partielle', PillTone.warning),
  paid('paid', 'Payée', PillTone.success),
  cancelled('cancelled', 'Annulée', PillTone.neutral);

  static InstallmentStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut d’échéance inconnu : $value'),
  );

  bool get isOpen => this == issued || this == partiallyPaid;
}

enum ReceiptState(final String key, final String label) {
  issued('issued', 'Quittance émise'),
  onDemand('on_demand', 'Quittance sur demande'),
  pending('pending', 'Quittance à émettre'),
  notDue('not_due', 'Pas de quittance due');

  static ReceiptState parse(String value) => values.firstWhere(
    (state) => state.key == value,
    orElse: () => throw FormatException('État de quittance inconnu : $value'),
  );

  bool get canIssue => this == pending || this == onDemand;
}

enum PaymentMethod(final String key, final String label) {
  transfer('transfer', 'Virement'),
  cheque('cheque', 'Chèque'),
  cash('cash', 'Espèces'),
  directDebit('direct_debit', 'Prélèvement'),
  chargeCredit('charge_credit', 'Crédit de charges'),
  card('card', 'Carte');

  static const recordable = [transfer, cheque, cash, directDebit, card];

  static PaymentMethod parse(String value) => values.firstWhere(
    (method) => method.key == value,
    orElse: () => throw FormatException('Moyen de paiement inconnu : $value'),
  );
}

enum PaymentStatus(final String key, final String label, final PillTone tone) {
  recorded('recorded', 'Enregistré', PillTone.success),
  cancelled('cancelled', 'Annulé', PillTone.neutral);

  static PaymentStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de paiement inconnu : $value'),
  );
}
