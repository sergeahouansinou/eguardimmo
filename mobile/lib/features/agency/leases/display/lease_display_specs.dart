import '../../../../core/display/list_display_options.dart';
import '../models/lease_enums.dart';
import '../models/lease_summary.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

int _optionalDate(DateTime? a, DateTime? b) {
  if (a == null || b == null) {
    if (a == b) return 0;
    return a == null ? 1 : -1;
  }
  return a.compareTo(b);
}

final leasesDisplay = ListDisplaySpec<LeaseSummary>(
  screenId: 'agence.baux.liste',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'debut',
      label: 'Date de début',
      compare: (a, b) => a.startsOn.compareTo(b.startsOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'fin',
      label: 'Date de fin',
      compare: (a, b) => _optionalDate(a.endDate, b.endDate),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
    SortOption(
      id: 'reference',
      label: 'Référence',
      compare: (a, b) => _text(a.reference, b.reference),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) =>
          _text(a.tenants.firstOrNull?.name, b.tenants.firstOrNull?.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'alerte',
      label: 'À surveiller',
      choices: const [
        FilterChoice(value: 'echeance', label: 'Échéance sous 90 jours'),
        FilterChoice(value: 'preavis', label: 'Préavis en cours'),
      ],
      matches: (item, value) => switch (value) {
        'echeance' => item.endsSoon(DateTime.now()),
        'preavis' => item.phase == LeasePhase.notice,
        _ => true,
      },
    ),
    FilterOption(
      id: 'terme',
      label: 'Durée',
      choices: const [
        FilterChoice(value: 'determinee', label: 'Avec date de fin'),
        FilterChoice(value: 'ouverte', label: 'Sans date de fin'),
      ],
      matches: (item, value) =>
          (item.endDate != null) == (value == 'determinee'),
    ),
  ],
  searchText: (item) => [
    item.reference,
    item.mainUnit?.label,
    ...item.tenants.map((tenant) => tenant.name),
  ],
  searchHint: 'Locataire ou lot',
);
