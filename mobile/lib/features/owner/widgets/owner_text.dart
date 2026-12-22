import '../../../core/models/money.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../models/owner_mandate.dart';

String percentText(int basisPoints) =>
    '${basisPoints ~/ 100},${(basisPoints % 100).toString().padLeft(2, '0')} %';

String tenthsPercentText(int tenths) => '${tenths ~/ 10},${tenths % 10} %';

String signedLoss(Money amount) => amount.minor == 0
    ? amount.text
    : '−${Money(amount.minor.abs(), amount.currency).text}';

String plural(int count, String one, String many) => count > 1 ? many : one;

const _shortMonths = [
  'Janv.',
  'Févr.',
  'Mars',
  'Avr.',
  'Mai',
  'Juin',
  'Juil.',
  'Août',
  'Sep.',
  'Oct.',
  'Nov.',
  'Déc.',
];

String shortMonth(DateTime date) => _shortMonths[date.month - 1];

String lowerMonthYear(DateTime date) => SpDates.monthYear(date).toLowerCase();

String feeText(MandateTerms terms) {
  final mode = terms.feeTaxMode == 'excl_tax' ? 'HT' : 'TTC';
  final basisPoints = terms.feeBasisPoints;
  final flat = terms.feeFlatAmount;
  final base = terms.feeKind == 'flat' && flat != null
      ? flat.text
      : percentText(basisPoints ?? 0);
  return '$base $mode';
}

String payoutDayText(int day) =>
    day == 1 ? 'le 1er de chaque mois' : 'le $day de chaque mois';

String mandateEndText(OwnerMandate mandate, {required bool withNotice}) {
  final end = mandate.endDate;
  if (end == null) return 'Sans date de fin';
  final notice = mandate.noticeMonths;
  final extra = withNotice
      ? (notice != null && notice > 0 ? ' · préavis $notice mois' : null)
      : (mandate.tacitRenewal ? ' · reconduction tacite' : null);
  return '${SpDates.full(end)}${extra ?? ''}';
}

String mandateStatusLabel(String status) => switch (status) {
  'active' => 'Actif',
  'suspended' => 'Suspendu',
  'terminated' => 'Terminé',
  'expired' => 'Expiré',
  _ => 'Inconnu',
};
