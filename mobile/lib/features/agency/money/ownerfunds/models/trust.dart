import '../../../../../core/models/money.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import 'owner_funds_enums.dart';

class const TrustCoverage({
  required final Money trustBank,
  required final Money ownerPayable,
  required final Money payoutsInTransit,
  required final Money securityDeposits,
  required final Money tenantAdvances,
  required final Money required,
  required final Money surplus,
  required final bool covered,
}) {
  factory TrustCoverage.fromJson(Map<String, Object?> json) => TrustCoverage(
    trustBank: Money.fromJson(json, 'trust_bank'),
    ownerPayable: Money.fromJson(json, 'owner_payable'),
    payoutsInTransit: Money.fromJson(json, 'payouts_in_transit'),
    securityDeposits: Money.fromJson(json, 'security_deposits'),
    tenantAdvances: Money.fromJson(json, 'tenant_advances'),
    required: Money.fromJson(json, 'required'),
    surplus: Money.fromJson(json, 'surplus'),
    covered: Json.boolean(json, 'covered'),
  );
}

class const TrustDeposit({
  required final String id,
  required final DepositStatus status,
  required final Money amount,
  required final DateTime executedOn,
  required final String bankReference,
  required final bool secondApproverRequired,
  required final DateTime? confirmedAt,
  required final bool confirmedSolo,
  required final DateTime? createdAt,
}) {
  factory TrustDeposit.fromJson(Map<String, Object?> json) => TrustDeposit(
    id: Json.string(json, 'id'),
    status: DepositStatus.parse(Json.string(json, 'status')),
    amount: Money.fromJson(json, 'amount'),
    executedOn: Json.day(json, 'executed_on'),
    bankReference: Json.string(json, 'bank_reference'),
    secondApproverRequired: Json.boolean(json, 'second_approver_required'),
    confirmedAt: Json.dateOrNull(json, 'confirmed_at'),
    confirmedSolo: Json.boolean(json, 'confirmed_solo'),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );

  static CursorPage<TrustDeposit> page(Object? body) =>
      CursorPages.parse(body, 'apports', TrustDeposit.fromJson);

  bool get canConfirm => status == DepositStatus.pending;
}

class const TrustTransfer({
  required final String id,
  required final TransferDirection direction,
  required final Money amount,
  required final DateTime executedOn,
  required final String? bankReference,
}) {
  factory TrustTransfer.fromJson(Map<String, Object?> json) => TrustTransfer(
    id: Json.string(json, 'id'),
    direction: TransferDirection.parse(Json.string(json, 'direction')),
    amount: Money.fromJson(json, 'amount'),
    executedOn: Json.day(json, 'executed_on'),
    bankReference: Json.stringOrNull(json, 'bank_reference'),
  );
}
