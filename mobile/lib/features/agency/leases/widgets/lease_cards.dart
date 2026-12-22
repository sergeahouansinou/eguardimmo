import '../../../../core/utils/formatters.dart';
import '../models/lease_enums.dart';
import '../models/lease_summary.dart';

String leasePeriod(LeaseSummary lease) => lease.endDate == null
    ? 'Depuis le ${Formatters.dateLong(lease.startsOn)}'
    : 'Du ${Formatters.dateLong(lease.startsOn)} au ${Formatters.dateLong(lease.endDate!)}';

List<String> leaseBadges(LeaseSummary lease, DateTime today) => [
  if (lease.isArchived) 'Archivé',
  if (lease.phase == LeasePhase.notice) 'Préavis en cours',
  if (lease.endsSoon(today)) 'Échéance sous 90 jours',
];
