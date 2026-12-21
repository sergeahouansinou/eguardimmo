import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'report_enums.dart';

class const ReportTotals({
  final Money? openingBalance,
  final Money? collected,
  final Money? fees,
  final Money? works,
  final Money? payout,
  final Money? adjustments,
  final Money? closingBalance,
}) {
  factory ReportTotals.fromJson(Map<String, Object?> json) => ReportTotals(
    openingBalance: Money.fromJsonOrNull(json, 'opening_balance'),
    collected: Money.fromJsonOrNull(json, 'collected'),
    fees: Money.fromJsonOrNull(json, 'fees'),
    works: Money.fromJsonOrNull(json, 'works'),
    payout: Money.fromJsonOrNull(json, 'payout'),
    adjustments: Money.fromJsonOrNull(json, 'adjustments'),
    closingBalance: Money.fromJsonOrNull(json, 'closing_balance'),
  );

  bool get isComputed => closingBalance != null;
}

/// Compte rendu de gestion tel que le serveur le décrit. Le nom du mandant
/// est absent d'un brouillon : le serveur ne le fige qu'à la génération.
class const ManagementReport({
  required final String id,
  required final String? number,
  required final ReportStatus status,
  required final String mandantId,
  required final String? mandantName,
  required final ReportPeriodKind periodKind,
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final String currency,
  required final List<ReportSection> sections,
  required final ReportOptions options,
  required final ReportTotals totals,
  required final bool notify,
  required final int lockVersion,
  required final DateTime createdAt,
  final String? supersedesId,
  final String? rectificationReason,
  final DateTime? scheduledFor,
  final DateTime? generatedAt,
  final DateTime? publishedAt,
  final DateTime? firstReadAt,
}) {
  factory ManagementReport.fromJson(Map<String, Object?> json) {
    final mandant = Json.child(json, 'mandant');
    final period = Json.child(json, 'period');
    final options = Json.child(json, 'options');
    return ManagementReport(
      id: Json.string(json, 'id'),
      number: Json.stringOrNull(json, 'number'),
      status: ReportStatus.parse(Json.string(json, 'status')),
      mandantId: Json.string(mandant, 'party_id'),
      mandantName: Json.stringOrNull(mandant, 'name'),
      periodKind: ReportPeriodKind.parse(Json.string(period, 'kind')),
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      currency: Json.string(json, 'currency'),
      sections: [
        for (final key in Json.strings(json, 'sections'))
          ReportSection.parse(key),
      ],
      options: ReportOptions(
        letterhead: Json.boolean(options, 'letterhead'),
        reminderDetail: Json.boolean(options, 'reminder_detail'),
        receiptsAttached: Json.boolean(options, 'receipts_attached'),
      ),
      totals: ReportTotals.fromJson(Json.child(json, 'totals')),
      notify: Json.boolean(json, 'notify'),
      lockVersion: Json.integer(json, 'lock_version'),
      createdAt: Json.date(json, 'created_at'),
      supersedesId: Json.stringOrNull(json, 'supersedes_id'),
      rectificationReason: Json.stringOrNull(json, 'rectification_reason'),
      scheduledFor: Json.dateOrNull(json, 'scheduled_for'),
      generatedAt: Json.dateOrNull(json, 'generated_at'),
      publishedAt: Json.dateOrNull(json, 'published_at'),
      firstReadAt: Json.dateOrNull(json, 'first_read_at'),
    );
  }

  bool get isScheduled => scheduledFor != null && status.isEditable;

  String get title => number ?? 'Compte rendu (${status.label.toLowerCase()})';
}

class const DueMandant({required final String id, required final String name}) {
  factory DueMandant.fromJson(Map<String, Object?> json) => DueMandant(
    id: Json.string(json, 'party_id'),
    name: Json.string(json, 'name'),
  );
}

class const ReportsDue({
  required final DateTime periodStart,
  required final DateTime periodEnd,
  required final List<DueMandant> mandants,
}) {
  factory ReportsDue.fromJson(Map<String, Object?> json) {
    final period = Json.child(json, 'period');
    return ReportsDue(
      periodStart: Json.day(period, 'start'),
      periodEnd: Json.day(period, 'end'),
      mandants: [
        for (final entry in Json.list(json['mandants'], 'mandants'))
          DueMandant.fromJson(Json.object(entry, 'mandant')),
      ],
    );
  }
}

class const ReportsList({
  required final List<ManagementReport> reports,
  final ReportsDue? due,
}) {}
