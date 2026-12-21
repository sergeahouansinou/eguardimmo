import '../../../../../core/display/list_display_options.dart';
import '../models/listing.dart';

const listingSortKeys = {
  'recent': 'created_at',
  'titre': 'title',
  'prix': 'price_minor',
};

int _same(ListingRow a, ListingRow b) => 0;

final listingsDisplay = ListDisplaySpec<ListingRow>(
  screenId: 'agence.annonces',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'recent',
      label: 'Création',
      compare: _same,
      ascendingLabel: 'Des plus anciennes aux plus récentes',
      descendingLabel: 'Des plus récentes aux plus anciennes',
    ),
    SortOption(
      id: 'titre',
      label: 'Titre',
      compare: _same,
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'prix',
      label: 'Prix',
      compare: _same,
      ascendingLabel: 'Du moins cher au plus cher',
      descendingLabel: 'Du plus cher au moins cher',
    ),
  ],
  searchText: (row) => [
    row.listing.title,
    row.listing.neighbourhood,
    row.listing.city?.name,
    row.listing.publicRef,
  ],
  searchHint: 'Titre, ville ou référence',
);
