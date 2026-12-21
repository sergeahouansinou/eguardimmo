import '../../../../core/display/list_display_options.dart';
import '../listings/models/lead.dart';
import '../models/visit_occurrence.dart';
import '../models/visit_status.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

ListDisplaySpec<VisitOccurrence> _visits(
  String screenId, {
  required bool past,
}) => ListDisplaySpec<VisitOccurrence>(
  screenId: screenId,
  modes: const [DisplayMode.list, DisplayMode.compact],
  defaultAscending: !past,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.compareInTime(b),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'prospect',
      label: 'Prospect',
      compare: (a, b) => _text(a.prospectName, b.prospectName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'bien',
      label: 'Bien et lot',
      compare: (a, b) => _text(a.place, b.place),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in VisitStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (item, value) => item.status.key == value,
    ),
  ],
  searchText: (item) => [
    item.prospectName,
    item.title,
    item.propertyName,
    item.unitReference,
  ],
  searchHint: 'Prospect, bien ou lot',
);

final upcomingVisitsDisplay = _visits('agence.visites.avenir', past: false);

final pastVisitsDisplay = _visits('agence.visites.passees', past: true);

final leadsDisplay = ListDisplaySpec<Lead>(
  screenId: 'agence.visites.demandes',
  modes: const [DisplayMode.list, DisplayMode.compact],
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Réception',
      compare: (a, b) => a.createdAt.compareTo(b.createdAt),
      ascendingLabel: 'De la plus ancienne à la plus récente',
      descendingLabel: 'De la plus récente à la plus ancienne',
    ),
    SortOption(
      id: 'annonce',
      label: 'Annonce',
      compare: (a, b) => _text(a.listingTitle, b.listingTitle),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'demandeur',
      label: 'Demandeur',
      compare: (a, b) => _text(a.requesterName, b.requesterName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (item) => [
    item.requesterName,
    item.listingTitle,
    item.requestedSlot,
    item.message,
  ],
  searchHint: 'Demandeur, annonce ou créneau',
);
