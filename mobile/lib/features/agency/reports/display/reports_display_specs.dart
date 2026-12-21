import '../../../../core/display/list_display_options.dart';
import '../models/management_report.dart';
import '../models/report_enums.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

final reportsDisplay = ListDisplaySpec<ManagementReport>(
  screenId: 'agence.comptes-rendus',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'periode',
      label: 'Période',
      compare: (a, b) => a.periodEnd.compareTo(b.periodEnd),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.mandantName, b.mandantName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'solde',
      label: 'Solde de clôture',
      compare: (a, b) => (a.totals.closingBalance?.minor ?? 0).compareTo(
        b.totals.closingBalance?.minor ?? 0,
      ),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in ReportStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (report, value) => report.status.key == value,
    ),
    FilterOption(
      id: 'planification',
      label: 'Publication',
      choices: const [
        FilterChoice(value: 'planifiee', label: 'Planifiée'),
        FilterChoice(value: 'rectificatif', label: 'Rectificatif'),
      ],
      matches: (report, value) => value == 'planifiee'
          ? report.isScheduled
          : report.supersedesId != null,
    ),
  ],
  searchText: (report) => [
    report.mandantName,
    report.number,
    report.status.label,
  ],
  searchHint: 'Mandant ou numéro',
);
