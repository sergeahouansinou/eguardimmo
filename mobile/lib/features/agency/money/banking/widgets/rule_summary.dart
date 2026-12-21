import '../../../../../core/utils/formatters.dart';
import '../models/bank_enums.dart';
import '../models/bank_rule.dart';

/// Résumé lisible des conditions d'une règle.
String ruleSummary(BankRule rule, String? currency) {
  String amount(int minor) =>
      currency == null ? '$minor' : Formatters.money(minor, currency: currency);
  final parts = <String>[
    if (rule.labelContains case final text?) 'libellé contient « $text »',
    if (rule.transactionCode case final code?) 'code $code',
    if (rule.direction case final direction?)
      direction == Direction.credit ? 'encaissement' : 'décaissement',
    if (rule.amountMin != null && rule.amountMax != null)
      'de ${amount(rule.amountMin!)} à ${amount(rule.amountMax!)}'
    else if (rule.amountMin != null)
      'à partir de ${amount(rule.amountMin!)}'
    else if (rule.amountMax != null)
      'jusqu’à ${amount(rule.amountMax!)}',
    if (rule.hasCounterparty) 'tiers connu',
  ];
  return parts.isEmpty ? 'Tous les mouvements' : parts.join(' · ');
}
