import '../../../../../core/models/money.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const PayoutItem({
  required final String id,
  required final String batchId,
  required final String mandantId,
  required final ItemStatus status,
  required final ExclusionReason? exclusionReason,
  required final Money net,
  required final Money feesSettled,
  required final String? bankLast4,
  required final DateTime? executedOn,
  required final String? bankReference,
  required final bool executedSolo,
  required final String? failureReason,
  required final int lockVersion,
}) {
  factory PayoutItem.fromJson(Map<String, Object?> json) => PayoutItem(
    id: Json.string(json, 'id'),
    batchId: Json.string(json, 'batch_id'),
    mandantId: Json.string(json, 'mandant_party_id'),
    status: ItemStatus.parse(Json.string(json, 'status')),
    exclusionReason: ExclusionReason.parseOrNull(
      Json.stringOrNull(json, 'exclusion_reason'),
    ),
    net: Money.fromJson(json, 'net_amount'),
    feesSettled: Money.fromJson(json, 'fees_settled_amount'),
    bankLast4: Json.stringOrNull(json, 'bank_last4'),
    executedOn: json['executed_on'] == null
        ? null
        : Json.day(json, 'executed_on'),
    bankReference: Json.stringOrNull(json, 'bank_reference'),
    executedSolo: Json.boolean(json, 'executed_solo'),
    failureReason: Json.stringOrNull(json, 'failure_reason'),
    lockVersion: Json.integer(json, 'lock_version'),
  );

  bool get isIncluded => status == ItemStatus.included;

  bool get canToggle =>
      status == ItemStatus.included ||
      (status == ItemStatus.excluded &&
          exclusionReason == ExclusionReason.manual);

  bool get isPending => status == ItemStatus.pending;

  bool get canReturn => status == ItemStatus.paid;
}

class const PayoutBatch({
  required final String id,
  required final String? number,
  required final BatchStatus status,
  required final String currency,
  required final int lockVersion,
  required final bool secondApproverRequired,
  required final DateTime? validatedAt,
  required final DateTime? cancelledAt,
  required final String? cancelReason,
  required final DateTime? createdAt,
  required final List<PayoutItem>? items,
}) {
  factory PayoutBatch.fromJson(Map<String, Object?> json) => PayoutBatch(
    id: Json.string(json, 'id'),
    number: Json.stringOrNull(json, 'number'),
    status: BatchStatus.parse(Json.string(json, 'status')),
    currency: Json.string(json, 'currency'),
    lockVersion: Json.integer(json, 'lock_version'),
    secondApproverRequired: Json.boolean(json, 'second_approver_required'),
    validatedAt: Json.dateOrNull(json, 'validated_at'),
    cancelledAt: Json.dateOrNull(json, 'cancelled_at'),
    cancelReason: Json.stringOrNull(json, 'cancel_reason'),
    createdAt: Json.dateOrNull(json, 'created_at'),
    items: json['items'] == null
        ? null
        : [
            for (final entry in Json.list(json['items'], 'items'))
              PayoutItem.fromJson(Json.object(entry, 'reversement')),
          ],
  );

  String get title => number ?? 'Lot en préparation';

  bool get isDraft => status == BatchStatus.draft;

  bool get canCancel =>
      status == BatchStatus.draft || status == BatchStatus.validated;

  bool get canExport =>
      status == BatchStatus.validated || status == BatchStatus.executed;

  PayoutBatch withItem(PayoutItem item) => PayoutBatch(
    id: id,
    number: number,
    status: status,
    currency: currency,
    lockVersion: lockVersion,
    secondApproverRequired: secondApproverRequired,
    validatedAt: validatedAt,
    cancelledAt: cancelledAt,
    cancelReason: cancelReason,
    createdAt: createdAt,
    items: [
      for (final current in items ?? const <PayoutItem>[])
        current.id == item.id ? item : current,
    ],
  );
}
