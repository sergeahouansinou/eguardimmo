import '../../../../../core/utils/json_reader.dart';
import 'bank_enums.dart';

class const BankRule({
  required final String id,
  required final String name,
  required final RuleAction action,
  required final bool strong,
  required final int position,
  required final bool active,
  required final int lockVersion,
  required final bool hasCounterparty,
  final String? labelContains,
  final String? transactionCode,
  final int? amountMin,
  final int? amountMax,
  final Direction? direction,
  final String? targetLeaseId,
  final IgnoreReason? ignoreReason,
}) {
  factory BankRule.fromJson(Map<String, Object?> json) {
    final direction = Json.stringOrNull(json, 'direction');
    final reason = Json.stringOrNull(json, 'ignore_reason');
    return BankRule(
      id: Json.string(json, 'id'),
      name: Json.string(json, 'name'),
      labelContains: Json.stringOrNull(json, 'label_contains'),
      hasCounterparty: Json.boolean(json, 'has_counterparty'),
      transactionCode: Json.stringOrNull(json, 'transaction_code'),
      amountMin: Json.integerOrNull(json, 'amount_min'),
      amountMax: Json.integerOrNull(json, 'amount_max'),
      direction: direction == null ? null : Direction.parse(direction),
      action: RuleAction.parse(Json.string(json, 'action')),
      targetLeaseId: Json.stringOrNull(json, 'target_lease_id'),
      ignoreReason: reason == null ? null : IgnoreReason.parse(reason),
      strong: Json.string(json, 'confidence') == 'strong',
      position: Json.integer(json, 'position'),
      active: Json.boolean(json, 'active'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }
}

class const BankRuleDraft({
  required final String name,
  required final RuleAction action,
  required final bool strong,
  required final bool active,
  final String labelContains = '',
  final String transactionCode = '',
  final int? amountMin,
  final int? amountMax,
  final Direction? direction,
  final String? targetLeaseId,
  final IgnoreReason? ignoreReason,
}) {
  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'label_contains': labelContains.trim().isEmpty
        ? null
        : labelContains.trim(),
    'transaction_code': transactionCode.trim().isEmpty
        ? null
        : transactionCode.trim(),
    'amount_min': amountMin,
    'amount_max': amountMax,
    'direction': direction?.key,
    'action': action.key,
    'target_lease_id': action == RuleAction.suggestLease ? targetLeaseId : null,
    'ignore_reason': action == RuleAction.suggestIgnore
        ? ignoreReason?.key
        : null,
    'confidence': strong ? 'strong' : 'weak',
    'active': active,
  };
}
