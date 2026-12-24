import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';

enum ReportStatus(final String label) {
  published('Publié'),
  superseded('Remplacé');

  static ReportStatus parse(String value) => switch (value) {
    'published' => published,
    'superseded' => superseded,
    _ => throw FormatException('Statut de relevé inconnu : $value'),
  };
}

class const ReportTotals({
  required final Money opening,
  required final Money collected,
  required final Money fees,
  required final Money works,
  required final Money payout,
  required final Money adjustments,
  required final Money closing,
}) {
  factory ReportTotals.fromJson(Map<String, Object?> json) => ReportTotals(
    opening: Money.fromJson(json, 'opening_balance'),
    collected: Money.fromJson(json, 'collected'),
    fees: Money.fromJson(json, 'fees'),
    works: Money.fromJson(json, 'works'),
    payout: Money.fromJson(json, 'payout'),
    adjustments: Money.fromJson(json, 'adjustments'),
    closing: Money.fromJson(json, 'closing_balance'),
  );
}

class const ReportSummary({
  required final String id,
  required final String number,
  required final ReportStatus status,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final ReportTotals totals,
  final String? agencyName,
  final String? supersedesId,
  final DateTime? publishedAt,
  final DateTime? firstReadAt,
}) {
  factory ReportSummary.fromJson(Map<String, Object?> json) {
    final period = Json.child(json, 'period');
    return ReportSummary(
      id: Json.string(json, 'id'),
      number: Json.string(json, 'number'),
      status: ReportStatus.parse(Json.string(json, 'status')),
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      totals: ReportTotals.fromJson(Json.child(json, 'totals')),
      agencyName: Json.stringOrNull(Json.child(json, 'agency'), 'name'),
      supersedesId: Json.stringOrNull(json, 'supersedes_id'),
      publishedAt: Json.dateOrNull(json, 'published_at'),
      firstReadAt: Json.dateOrNull(json, 'first_read_at'),
    );
  }

  bool get isSuperseded => status == ReportStatus.superseded;

  bool get isNew => status == ReportStatus.published && firstReadAt == null;

  bool get isRectification => supersedesId != null;

  bool get hasWorks => !totals.works.isZero;
}
