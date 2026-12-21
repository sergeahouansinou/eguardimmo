import '../../../../core/display/list_display_options.dart';
import '../models/property.dart';
import '../viewmodels/unit_list_viewmodel.dart';

class const PropertyRow({
  required final PropertySummary property,
  final UnitCover? cover,
}) {}

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

const _stateChoices = [
  FilterChoice(value: 'actif', label: 'Actifs'),
  FilterChoice(value: 'archive', label: 'Archivés'),
];

bool _stateMatches(bool archived, String value) =>
    archived == (value == 'archive');

final propertiesDisplay = ListDisplaySpec<PropertyRow>(
  screenId: 'agence.biens',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.property.name, b.property.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'ville',
      label: 'Ville',
      compare: (a, b) =>
          _text(a.property.address.city, b.property.address.city),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'lots',
      label: 'Nombre de lots',
      compare: (a, b) =>
          a.property.activeUnitsCount.compareTo(b.property.activeUnitsCount),
      ascendingLabel: 'Du moins au plus de lots',
      descendingLabel: 'Du plus au moins de lots',
    ),
  ],
  filters: [
    FilterOption(
      id: 'type',
      label: 'Type',
      choices: [
        for (final type in PropertyType.values)
          FilterChoice(value: type.key, label: type.label),
      ],
      matches: (row, value) => row.property.type.key == value,
    ),
    FilterOption(
      id: 'etat',
      label: 'Statut',
      choices: _stateChoices,
      matches: (row, value) => _stateMatches(row.property.isArchived, value),
    ),
  ],
  searchText: (row) => [
    row.property.name,
    row.property.address.line1,
    row.property.address.city,
    row.property.address.postalCode,
  ],
  searchHint: 'Nom, adresse, ville',
);

const _unitTypes = [
  FilterChoice(value: 'apartment', label: 'Appartement'),
  FilterChoice(value: 'house', label: 'Maison'),
  FilterChoice(value: 'studio', label: 'Studio'),
  FilterChoice(value: 'parking', label: 'Parking'),
  FilterChoice(value: 'garage', label: 'Garage'),
  FilterChoice(value: 'cellar', label: 'Cave'),
  FilterChoice(value: 'commercial_premises', label: 'Local commercial'),
  FilterChoice(value: 'office', label: 'Bureau'),
  FilterChoice(value: 'land', label: 'Terrain'),
];

ListDisplaySpec<UnitRow> unitsDisplay(String screenId) =>
    ListDisplaySpec<UnitRow>(
      screenId: screenId,
      sorts: [
        SortOption(
          id: 'reference',
          label: 'Référence',
          compare: (a, b) => _text(a.unit.reference, b.unit.reference),
          ascendingLabel: 'De A à Z',
          descendingLabel: 'De Z à A',
        ),
        SortOption(
          id: 'bien',
          label: 'Bien',
          compare: (a, b) {
            final byProperty = _text(a.unit.propertyName, b.unit.propertyName);
            return byProperty != 0
                ? byProperty
                : _text(a.unit.reference, b.unit.reference);
          },
          ascendingLabel: 'De A à Z',
          descendingLabel: 'De Z à A',
        ),
        SortOption(
          id: 'surface',
          label: 'Surface',
          compare: (a, b) => (a.unit.surfaceHundredths ?? 0).compareTo(
            b.unit.surfaceHundredths ?? 0,
          ),
          ascendingLabel: 'De la plus petite à la plus grande',
          descendingLabel: 'De la plus grande à la plus petite',
        ),
        SortOption(
          id: 'etage',
          label: 'Étage',
          compare: (a, b) =>
              (a.unit.floor ?? -100).compareTo(b.unit.floor ?? -100),
          ascendingLabel: 'Du plus bas au plus haut',
          descendingLabel: 'Du plus haut au plus bas',
        ),
      ],
      filters: [
        FilterOption(
          id: 'occupation',
          label: 'Occupation',
          choices: const [
            FilterChoice(value: 'libre', label: 'Libres'),
            FilterChoice(value: 'loue', label: 'Loués'),
          ],
          matches: (row, value) =>
              !row.unit.isArchived &&
              row.occupancy != null &&
              row.isOccupied == (value == 'loue'),
        ),
        FilterOption(
          id: 'etat',
          label: 'Statut',
          choices: _stateChoices,
          matches: (row, value) => _stateMatches(row.unit.isArchived, value),
        ),
        FilterOption(
          id: 'type',
          label: 'Type de lot',
          choices: _unitTypes,
          matches: (row, value) => row.unit.type.key == value,
        ),
      ],
      searchText: (row) => [
        row.unit.reference,
        row.unit.propertyName,
        row.unit.type.label,
        row.occupancy?.lease?.tenantNames,
      ],
      searchHint: 'Référence, bien, locataire',
    );
