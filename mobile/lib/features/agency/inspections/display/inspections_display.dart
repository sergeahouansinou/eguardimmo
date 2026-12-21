import '../../../../core/display/list_display_options.dart';
import '../models/inspection.dart';
import '../models/inspection_row.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

final inspectionsDisplay = ListDisplaySpec<InspectionRow>(
  screenId: 'agence.etats-des-lieux',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.performedOn.compareTo(b.performedOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'bien',
      label: 'Bien',
      compare: (a, b) => _text(a.unitLabel, b.unitLabel),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) =>
          _text(a.tenantNames.firstOrNull, b.tenantNames.firstOrNull),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'type',
      label: 'Type',
      choices: [
        for (final kind in InspectionKind.values)
          FilterChoice(value: kind.key, label: kind.label),
      ],
      matches: (item, value) => item.kind.key == value,
    ),
    FilterOption(
      id: 'publication',
      label: 'Publication',
      choices: const [
        FilterChoice(value: 'brouillon', label: 'Brouillons'),
        FilterChoice(value: 'publie', label: 'Publiés au locataire'),
      ],
      matches: (item, value) => item.isPublished == (value == 'publie'),
    ),
    FilterOption(
      id: 'signature',
      label: 'Signatures',
      choices: const [
        FilterChoice(value: 'signe', label: 'Signés'),
        FilterChoice(value: 'non-signe', label: 'Non signés'),
      ],
      matches: (item, value) => item.isSigned == (value == 'signe'),
    ),
    FilterOption(
      id: 'auteur',
      label: 'Réalisé par',
      choices: [
        for (final performer in InspectionPerformer.values)
          FilterChoice(value: performer.key, label: performer.label),
      ],
      matches: (item, value) => item.performer.key == value,
    ),
  ],
  searchText: (item) => [
    item.unitLabel,
    item.addressLine,
    item.leaseReference,
    ...item.tenantNames,
  ],
  searchHint: 'Bien, locataire, bail',
);
