import '../../../../core/display/list_display_options.dart';
import '../models/supplier_directory.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

final suppliersDisplay = ListDisplaySpec<SupplierRow>(
  screenId: 'agence.prestataires',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'prefere',
      label: 'Préférés',
      compare: (a, b) {
        final byPreference = (b.profile.preferred ? 1 : 0).compareTo(
          a.profile.preferred ? 1 : 0,
        );
        return byPreference != 0 ? byPreference : _text(a.name, b.name);
      },
      ascendingLabel: 'Les préférés d’abord',
      descendingLabel: 'Les préférés en dernier',
    ),
  ],
  filters: [
    FilterOption(
      id: 'prefere',
      label: 'Préférence',
      choices: const [
        FilterChoice(value: 'oui', label: 'Préférés'),
        FilterChoice(value: 'non', label: 'Non préférés'),
      ],
      matches: (row, value) => row.profile.preferred == (value == 'oui'),
    ),
  ],
  searchText: (row) => [row.name, row.tradeLabel, row.profile.paymentLabel],
  searchHint: 'Nom ou métier',
);
