import '../../../../../core/utils/formatters.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';

/// Libellés de la planche « Contrat » qui diffèrent de ceux du reste du module.
abstract final class LeaseDetailTexts() {
  static const _regimes = {
    'fr.residential.unfurnished': 'Logement vide · loi du 6 juillet 1989',
    'fr.residential.furnished': 'Logement meublé',
    'fr.residential.mobility': 'Bail mobilité',
    'fr.common_law': 'Droit commun (parking, garage)',
  };

  static String regime(String key) => _regimes[key] ?? key;

  static String perPeriod(Periodicity periodicity) => switch (periodicity) {
    Periodicity.monthly => '/ mois',
    Periodicity.quarterly => '/ trimestre',
    Periodicity.semiannual => '/ semestre',
    Periodicity.annual => '/ an',
  };

  static String dueDay(int day, Periodicity periodicity) =>
      'Le $day de chaque ${switch (periodicity) {
        Periodicity.monthly => 'mois',
        Periodicity.quarterly => 'trimestre',
        Periodicity.semiannual => 'semestre',
        Periodicity.annual => 'année',
      }}';

  static String billing(BillingTiming timing) => switch (timing) {
    BillingTiming.advance => 'À échoir',
    BillingTiming.arrears => 'Échu',
  };

  static bool isTenseZone(Lease lease) =>
      lease.jurisdictionData['tense_zone'] == true;

  /// Préavis du locataire (mois) : 1 en zone tendue, 3 sinon pour un bail vide ;
  /// 1 pour un meublé ou une mobilité ; inconnu hors de ces régimes.
  static int? tenantNoticeMonths(Lease lease) =>
      switch (lease.summary.regimeKey) {
        'fr.residential.unfurnished' => isTenseZone(lease) ? 1 : 3,
        'fr.residential.furnished' || 'fr.residential.mobility' => 1,
        _ => null,
      };

  static DateTime? tenantNoticeDeadline(Lease lease) {
    final months = tenantNoticeMonths(lease);
    final end = lease.summary.endDate;
    if (months == null || end == null) return null;
    final departure = DateTime(end.year, end.month, end.day + 1);
    return DateTime(
      departure.year,
      departure.month - months,
      departure.day - 1,
    );
  }

  static String period(Lease lease) {
    final end = lease.summary.endDate;
    final start = Formatters.dateLong(lease.summary.startsOn);
    if (end == null) return 'Depuis le $start';
    return '$start → ${Formatters.dateLong(end)}';
  }

  static String revisionIn(DateTime today, DateTime on) {
    final day = DateTime(today.year, today.month, today.day);
    final days = on.difference(day).inDays;
    if (days < 0) return 'Échue';
    if (days == 0) return 'Aujourd’hui';
    var months =
        (on.year - day.year) * 12 +
        on.month -
        day.month -
        (on.day < day.day ? 1 : 0);
    if (months < 0) months = 0;
    if (months == 0) return 'Dans $days jour${days > 1 ? 's' : ''}';
    return 'Dans $months mois';
  }

  static String rejectionLabel(InsuranceRejection reason) => switch (reason) {
    InsuranceRejection.unreadable => 'Document illisible',
    InsuranceRejection.wrongPerson =>
      'Justificatif au nom d’une autre personne',
    InsuranceRejection.wrongAddress => 'Adresse différente du logement',
    InsuranceRejection.expired => 'Attestation expirée',
    InsuranceRejection.missingRentalRisks => 'Risques locatifs non couverts',
    InsuranceRejection.other => 'Autre motif',
  };
}
