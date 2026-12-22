import '../models/rent_enums.dart';
import '../models/rent_payment.dart';

String paymentConfirmation(RentPayment recorded) {
  final issued = recorded.receipts.values
      .where((state) => state == ReceiptState.issued)
      .length;
  final onDemand = recorded.receipts.values.any(
    (state) => state == ReceiptState.onDemand,
  );
  final receipts = issued > 0
      ? ' · $issued quittance${issued > 1 ? 's' : ''} émise${issued > 1 ? 's' : ''}'
      : onDemand
      ? ' · quittance sur demande (chèque)'
      : '';
  return 'Paiement de ${recorded.amount.text} enregistré$receipts';
}
