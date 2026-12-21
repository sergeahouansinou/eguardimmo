import '../../../../core/display/list_display_options.dart';
import '../models/tenant_summary.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

final tenantsDisplay = ListDisplaySpec<TenantSummary>(
  screenId: 'agence.locataires',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'dette',
      label: 'Dette',
      compare: (a, b) => (a.debt?.minor ?? 0).compareTo(b.debt?.minor ?? 0),
      ascendingLabel: 'De la plus petite à la plus grande',
      descendingLabel: 'De la plus grande à la plus petite',
    ),
    SortOption(
      id: 'retard',
      label: 'Retard',
      compare: (a, b) => (a.daysOverdue ?? -1).compareTo(b.daysOverdue ?? -1),
      ascendingLabel: 'Du moins en retard au plus en retard',
      descendingLabel: 'Du plus en retard au moins en retard',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'Situation',
      choices: [
        for (final state in TenantState.values)
          FilterChoice(value: state.name, label: state.label),
      ],
      matches: (item, value) => item.state.name == value,
    ),
    FilterOption(
      id: 'dette',
      label: 'Dette',
      choices: const [
        FilterChoice(value: 'avec', label: 'Avec une dette'),
        FilterChoice(value: 'sans', label: 'À jour'),
      ],
      matches: (item, value) => item.inDebt == (value == 'avec'),
    ),
    FilterOption(
      id: 'archive',
      label: 'Fiche',
      choices: const [
        FilterChoice(value: 'actifs', label: 'Actifs'),
        FilterChoice(value: 'archives', label: 'Archivés'),
      ],
      matches: (item, value) => item.isArchived == (value == 'archives'),
    ),
  ],
  searchText: (item) => [
    item.name,
    item.party.email,
    item.party.phone,
    item.unitLabel,
  ],
  searchHint: 'Nom, e-mail, téléphone, bien',
);
