import '../../../../../core/utils/formatters.dart';
import 'invoice_enums.dart';

/// Règlement reçu : montant en unités mineures de la devise de la facture.
class const PaymentInput({
  required final int amount,
  required final PaymentMethod method,
  required final DateTime paidOn,
  final String? reference,
}) {
  Map<String, Object?> toJson() => {
    'amount': amount,
    'method': method.key,
    'paid_on': Formatters.isoDate(paidOn),
    'reference': ?reference,
  };

  String get fingerprint =>
      '$amount|${method.key}|${Formatters.isoDate(paidOn)}|$reference';
}

class const CreditLineInput(final String lineId, final int quantityMilli) {}

/// Avoir total (toutes les quantités restantes) ou partiel (quantités par
/// ligne d'origine) ; jamais de montant : le serveur reprend prix et taux.
class const CreditNoteInput({
  required final String reason,
  final bool full = false,
  final List<CreditLineInput> lines = const [],
}) {
  Map<String, Object?> toJson() => {
    'reason': reason,
    'full': full,
    if (!full)
      'lines': [
        for (final line in lines)
          {'line_id': line.lineId, 'quantity_milli': line.quantityMilli},
      ],
  };

  String get fingerprint => [
    reason,
    full,
    for (final line in lines) '${line.lineId}:${line.quantityMilli}',
  ].join('|');
}
