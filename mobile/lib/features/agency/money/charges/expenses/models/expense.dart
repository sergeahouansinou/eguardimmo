import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';

/// Dépense telle que la renvoie le serveur : `files` liste les identifiants
/// des pièces jointes, `posted` indique qu'une écriture comptable existe.
class const Expense({
  required final String id,
  required final String propertyId,
  required final String? unitId,
  required final ExpenseKind kind,
  required final String categoryTermId,
  required final String? payeeLabel,
  required final String? reference,
  required final DateTime documentOn,
  required final DateTime serviceFrom,
  required final DateTime serviceTo,
  required final Money totalGross,
  required final Money taxAmount,
  required final Money recoverableAmount,
  required final String? recoverableRubric,
  required final ExpenseSettlement settlement,
  required final DateTime? paidOn,
  required final ExpenseStatus status,
  required final String? cancelReason,
  required final bool posted,
  required final List<String> files,
  required final DateTime? createdAt,
}) {
  factory Expense.fromJson(Map<String, Object?> json) => Expense(
    id: Json.string(json, 'id'),
    propertyId: Json.string(json, 'property_id'),
    unitId: Json.stringOrNull(json, 'unit_id'),
    kind: ExpenseKind.parse(Json.string(json, 'kind')),
    categoryTermId: Json.string(json, 'category_term_id'),
    payeeLabel: Json.stringOrNull(json, 'payee_label'),
    reference: Json.stringOrNull(json, 'reference'),
    documentOn: Json.day(json, 'document_on'),
    serviceFrom: Json.day(json, 'service_from'),
    serviceTo: Json.day(json, 'service_to'),
    totalGross: Money.fromJson(json, 'total_gross'),
    taxAmount: Money.fromJson(json, 'tax_amount'),
    recoverableAmount: Money.fromJson(json, 'recoverable_amount'),
    recoverableRubric: Json.stringOrNull(json, 'recoverable_rubric'),
    settlement: ExpenseSettlement.parse(Json.string(json, 'settlement')),
    paidOn: json['paid_on'] == null ? null : Json.day(json, 'paid_on'),
    status: ExpenseStatus.parse(Json.string(json, 'status')),
    cancelReason: Json.stringOrNull(json, 'cancel_reason'),
    posted: Json.boolean(json, 'posted'),
    files: Json.strings(json, 'files'),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );

  String get title => payeeLabel ?? reference ?? 'Dépense';

  bool get cancellable => status != ExpenseStatus.cancelled;

  bool get awaitsApproval => status == ExpenseStatus.pendingApproval;

  bool get acceptsFiles => status != ExpenseStatus.cancelled;
}
