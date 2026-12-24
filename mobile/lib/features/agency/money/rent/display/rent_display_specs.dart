import '../../../../../core/display/list_display_options.dart';
import '../models/rent_overview.dart';

int _text(String? a, String? b) =>
    (a ?? '').toLowerCase().compareTo((b ?? '').toLowerCase());

const _oldestFirst = 'Du plus ancien au plus récent';
const _newestFirst = 'Du plus récent au plus ancien';
const _smallestFirst = 'Du plus petit au plus grand';
const _largestFirst = 'Du plus grand au plus petit';

final overviewDisplay = ListDisplaySpec<OverviewRow>(
  screenId: 'argent.loyers',
  sorts: [
    SortOption(
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.dueDate.compareTo(b.dueDate),
      ascendingLabel: _oldestFirst,
      descendingLabel: _newestFirst,
    ),
    SortOption(
      id: 'reste',
      label: 'Reste dû',
      compare: (a, b) => a.outstanding.minor.compareTo(b.outstanding.minor),
      ascendingLabel: _smallestFirst,
      descendingLabel: _largestFirst,
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenantName, b.tenantName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (row) => [row.tenantName, row.leaseReference, row.unitLabel],
  searchHint: 'Locataire, bail, bien',
);
