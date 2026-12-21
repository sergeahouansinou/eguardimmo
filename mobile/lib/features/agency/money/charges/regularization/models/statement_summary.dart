import '../../../../../../core/models/money.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../common/models/charges_enums.dart';

class const StatementSummary({
  required final String id,
  required final String exerciseId,
  required final String leaseId,
  required final String? number,
  required final StatementStatus status,
  required final int occupiedDays,
  required final Money shareTotal,
  required final Money provisionsCalled,
  required final Money provisionsUnpaid,
  required final Money balance,
  required final Money suggestedMonthlyProvision,
  required final StatementSettlement? settlement,
  required final DateTime? notBefore,
  required final DateTime? issuedAt,
  required final String? supersedesId,
  required final String? failureReason,
  required final int lockVersion,
}) {
  factory StatementSummary.fromJson(Map<String, Object?> json) {
    final settlement = Json.stringOrNull(json, 'settlement');
    return StatementSummary(
      id: Json.string(json, 'id'),
      exerciseId: Json.string(json, 'exercise_id'),
      leaseId: Json.string(json, 'lease_id'),
      number: Json.stringOrNull(json, 'number'),
      status: StatementStatus.parse(Json.string(json, 'status')),
      occupiedDays: Json.integer(json, 'occupied_days'),
      shareTotal: Money.fromJson(json, 'share_total'),
      provisionsCalled: Money.fromJson(json, 'provisions_called'),
      provisionsUnpaid: Money.fromJson(json, 'provisions_unpaid'),
      balance: Money.fromJson(json, 'balance'),
      suggestedMonthlyProvision: Money.fromJson(
        json,
        'suggested_monthly_provision',
      ),
      settlement: settlement == null
          ? null
          : StatementSettlement.parse(settlement),
      notBefore: Json.dateOrNull(json, 'not_before'),
      issuedAt: Json.dateOrNull(json, 'issued_at'),
      supersedesId: Json.stringOrNull(json, 'supersedes_id'),
      failureReason: Json.stringOrNull(json, 'failure_reason'),
      lockVersion: Json.integer(json, 'lock_version'),
    );
  }

  String get title => number ?? 'Aperçu';

  String get balanceLabel {
    if (balance.minor > 0) return 'À payer par le locataire';
    if (balance.minor < 0) return 'À rendre au locataire';
    return 'Soldé';
  }

  Money get balanceAbsolute => Money(balance.minor.abs(), balance.currency);

  String? get failureText => switch (failureReason) {
    null => null,
    'charges_pdf_unavailable' => 'Le service de PDF était indisponible : reprenez l’émission, le numéro est conservé.',
    'charges_issue_failed' =>
      'Une erreur imprévue a interrompu l’émission de ce bail : reprenez-la.',
    final other => other,
  };
}
