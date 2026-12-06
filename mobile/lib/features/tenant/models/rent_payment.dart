import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import 'installment.dart';

enum PaymentMethod(final String label) {
  transfer('Virement'),
  cheque('Chèque'),
  cash('Espèces'),
  directDebit('Prélèvement'),
  card('Carte bancaire'),
  chargeCredit('Crédit de régularisation des charges');

  static PaymentMethod parse(String value) => switch (value) {
    'transfer' => transfer,
    'cheque' => cheque,
    'cash' => cash,
    'direct_debit' => directDebit,
    'card' => card,
    'charge_credit' => chargeCredit,
    _ => throw FormatException('Mode de paiement inconnu : $value'),
  };
}

class const RentPayment({
  required final String id,
  required final LeaseRef lease,
  required final bool cancelled,
  required final PaymentMethod method,
  required final Money amount,
  required final DateTime receivedOn,
  final DateTime? cancelledOn,
  final Map<String, Money>? allocations,
}) {
  factory RentPayment.fromJson(Map<String, Object?> json) {
    final status = Json.string(json, 'status');
    if (status != 'recorded' && status != 'cancelled') {
      throw FormatException('Statut de paiement inconnu : $status');
    }
    return RentPayment(
      id: Json.string(json, 'id'),
      lease: LeaseRef.fromJson(json, 'lease'),
      cancelled: status == 'cancelled',
      method: PaymentMethod.parse(Json.string(json, 'method')),
      amount: Money.fromJson(json, 'amount'),
      receivedOn: Json.day(json, 'received_on'),
      cancelledOn: json['cancelled_on'] == null
          ? null
          : Json.day(json, 'cancelled_on'),
      allocations: json['allocations'] == null
          ? null
          : {
              for (final entry in Json.list(json['allocations'], 'imputations'))
                Json.string(Json.object(entry, 'imputation'), 'installment_id'):
                    Money.fromJson(Json.object(entry, 'imputation'), 'amount'),
            },
    );
  }
}
