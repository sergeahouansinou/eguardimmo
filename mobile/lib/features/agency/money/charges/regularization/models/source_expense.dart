import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';

/// Dépense enregistrée proposée comme source d'un poste.
class const SourceExpense({
  required final String id,
  required final DateTime documentOn,
  required final String? payeeLabel,
  required final String? reference,
  required final Money totalGross,
  required final Money recoverableAmount,
}) {
  factory SourceExpense.fromJson(Map<String, Object?> json) => SourceExpense(
    id: Json.string(json, 'id'),
    documentOn: Json.day(json, 'document_on'),
    payeeLabel: Json.stringOrNull(json, 'payee_label'),
    reference: Json.stringOrNull(json, 'reference'),
    totalGross: Money.fromJson(json, 'total_gross'),
    recoverableAmount: Money.fromJson(json, 'recoverable_amount'),
  );

  String get title => payeeLabel ?? reference ?? 'Dépense';
}
