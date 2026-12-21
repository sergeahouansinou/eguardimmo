import '../../../../core/display/list_display_options.dart';
import '../models/analytics_models.dart';

final analyticsMandantsDisplay = ListDisplaySpec<AnalyticsMandant>(
  screenId: 'agence.analytique.mandants',
  defaultAscending: false,
  modes: const [DisplayMode.list, DisplayMode.compact],
  sorts: [
    SortOption(
      id: 'net',
      label: 'Net',
      compare: (a, b) => a.net.minor.compareTo(b.net.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'revenus',
      label: 'Revenus',
      compare: (a, b) => a.revenue.minor.compareTo(b.revenue.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'depenses',
      label: 'Dépenses',
      compare: (a, b) => a.expenses.minor.compareTo(b.expenses.minor),
      ascendingLabel: 'Des moins élevées aux plus élevées',
      descendingLabel: 'Des plus élevées aux moins élevées',
    ),
    SortOption(
      id: 'lots',
      label: 'Lots',
      compare: (a, b) => a.unitCount.compareTo(b.unitCount),
      ascendingLabel: 'Du moins au plus de lots',
      descendingLabel: 'Du plus au moins de lots',
    ),
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) =>
          ListDisplaySpec.fold(a.label)
              .compareTo(ListDisplaySpec.fold(b.label)),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (item) => [item.label],
  searchHint: 'Nom du mandant',
);
