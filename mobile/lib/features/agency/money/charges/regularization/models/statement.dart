import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';
import 'statement_summary.dart';

class const StatementLine({
  required final String itemId,
  required final String label,
  required final String rubric,
  required final String splitLabel,
  required final Money itemAmount,
  required final int? weight,
  required final int? denominator,
  required final int days,
  required final Money share,
}) {
  factory StatementLine.fromJson(Map<String, Object?> json) => StatementLine(
    itemId: Json.string(json, 'item_id'),
    label: Json.string(json, 'label'),
    rubric: Json.string(json, 'rubric'),
    splitLabel: Json.string(json, 'split_label'),
    itemAmount: Money.fromJson(json, 'item_amount'),
    weight: Json.integerOrNull(json, 'weight'),
    denominator: Json.integerOrNull(json, 'denominator'),
    days: Json.integer(json, 'days'),
    share: Money.fromJson(json, 'share'),
  );
}

class const StatementFile({
  required final String id,
  required final String label,
  required final bool tenantVisible,
  required final DateTime? visibleUntil,
}) {
  factory StatementFile.fromJson(Map<String, Object?> json) => StatementFile(
    id: Json.string(json, 'id'),
    label: Json.string(json, 'label'),
    tenantVisible: Json.boolean(json, 'tenant_visible'),
    visibleUntil: Json.dateOrNull(json, 'visible_until'),
  );
}

class const StatementPlan({
  required final String id,
  required final String reason,
  required final DateTime? recordedAt,
}) {
  factory StatementPlan.fromJson(Map<String, Object?> json) => StatementPlan(
    id: Json.string(json, 'id'),
    reason: Json.string(json, 'reason'),
    recordedAt: Json.dateOrNull(json, 'recorded_at'),
  );
}

class const Statement({
  required final StatementSummary summary,
  required final StatementPlan? plan,
  required final List<StatementLine> lines,
  required final List<StatementFile> files,
}) {
  factory Statement.fromJson(Map<String, Object?> json) => Statement(
    summary: StatementSummary.fromJson(json),
    plan: json['plan'] == null
        ? null
        : StatementPlan.fromJson(Json.child(json, 'plan')),
    lines: [
      for (final entry in Json.list(json['lines'], 'lignes'))
        StatementLine.fromJson(Json.object(entry, 'ligne')),
    ],
    files: [
      for (final entry in Json.list(json['files'], 'pièces'))
        StatementFile.fromJson(Json.object(entry, 'pièce')),
    ],
  );

  bool get issued => summary.status == StatementStatus.issued;

  bool get canPlan =>
      issued &&
      summary.balance.minor > 0 &&
      summary.settlement != StatementSettlement.plan12 &&
      plan == null;
}
