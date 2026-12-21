import '../../../../../core/models/money.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const MandantRef(final String id, final String name) {
  factory MandantRef.fromJson(Map<String, Object?> json) =>
      MandantRef(Json.string(json, 'id'), Json.string(json, 'display_name'));
}

class const PayoutRow({
  required final MandantRef mandant,
  required final int unitCount,
  required final Money collected,
  required final Money? fees,
  required final Money payable,
  required final String? bankLast4,
  required final DateTime? scheduledOn,
  required final PayoutState state,
  required final BlockedReason? blockedReason,
  required final String? batchId,
}) {
  factory PayoutRow.fromJson(Map<String, Object?> json) => PayoutRow(
    mandant: MandantRef.fromJson(Json.child(json, 'mandant')),
    unitCount: Json.integer(json, 'unit_count'),
    collected: Money.fromJson(json, 'collected'),
    fees: Money.fromJsonOrNull(json, 'fees'),
    payable: Money.fromJson(json, 'payable'),
    bankLast4: Json.stringOrNull(json, 'bank_last4'),
    scheduledOn: json['scheduled_on'] == null
        ? null
        : Json.day(json, 'scheduled_on'),
    state: PayoutState.parse(Json.string(json, 'state')),
    blockedReason: BlockedReason.parseOrNull(
      Json.stringOrNull(json, 'blocked_reason'),
    ),
    batchId: Json.stringOrNull(json, 'batch_id'),
  );
}

class const LastRun({
  required final String batchId,
  required final String? number,
  required final DateTime executedOn,
  required final int transfers,
  required final Money total,
}) {
  factory LastRun.fromJson(Map<String, Object?> json) => LastRun(
    batchId: Json.string(json, 'batch_id'),
    number: Json.stringOrNull(json, 'number'),
    executedOn: Json.day(json, 'executed_on'),
    transfers: Json.integer(json, 'transfers'),
    total: Money.fromJson(json, 'total'),
  );
}

class const UnpaidNotice({
  required final int installments,
  required final int unitCount,
  required final Money amount,
}) {}

class const PayoutsOverview({
  required final String month,
  required final bool available,
  required final List<PayoutRow> rows,
  required final Money toPay,
  required final DateTime? scheduledOn,
  required final LastRun? lastRun,
  required final UnpaidNotice unpaid,
  required final int paidCount,
}) {
  factory PayoutsOverview.fromJson(Map<String, Object?> json) {
    final kpis = Json.child(json, 'kpis');
    final toPay = Json.child(kpis, 'to_pay');
    final unpaid = Json.child(json, 'unpaid');
    final lastRun = Json.childOrNull(kpis, 'last_run');
    return PayoutsOverview(
      month: Json.string(json, 'month'),
      available: Json.boolean(json, 'available'),
      rows: [
        for (final entry in Json.list(json['rows'], 'rows'))
          PayoutRow.fromJson(Json.object(entry, 'ligne')),
      ],
      toPay: Money.fromJson(toPay, 'payable'),
      scheduledOn: toPay['scheduled_on'] == null
          ? null
          : Json.day(toPay, 'scheduled_on'),
      lastRun: lastRun == null ? null : LastRun.fromJson(lastRun),
      unpaid: UnpaidNotice(
        installments: Json.integer(unpaid, 'installments'),
        unitCount: Json.integer(unpaid, 'unit_count'),
        amount: Money.fromJson(unpaid, 'amount'),
      ),
      paidCount: Json.integer(Json.child(json, 'counts'), 'paid'),
    );
  }

  Map<String, String> get names => {
    for (final row in rows) row.mandant.id: row.mandant.name,
  };
}

class const PayoutHistoryEntry({
  required final String id,
  required final String batchId,
  required final String? batchNumber,
  required final ItemStatus status,
  required final DateTime? executedOn,
  required final Money net,
  required final Money feesSettled,
  required final String? bankLast4,
  required final String? bankReference,
  required final MandantRef mandant,
}) {
  factory PayoutHistoryEntry.fromJson(Map<String, Object?> json) =>
      PayoutHistoryEntry(
        id: Json.string(json, 'id'),
        batchId: Json.string(json, 'batch_id'),
        batchNumber: Json.stringOrNull(json, 'batch_number'),
        status: ItemStatus.parse(Json.string(json, 'status')),
        executedOn: json['executed_on'] == null
            ? null
            : Json.day(json, 'executed_on'),
        net: Money.fromJson(json, 'net'),
        feesSettled: Money.fromJson(json, 'fees_settled'),
        bankLast4: Json.stringOrNull(json, 'bank_last4'),
        bankReference: Json.stringOrNull(json, 'bank_reference'),
        mandant: MandantRef.fromJson(Json.child(json, 'mandant')),
      );

  static CursorPage<PayoutHistoryEntry> page(Object? body) =>
      CursorPages.parse(body, 'historique', PayoutHistoryEntry.fromJson);
}
