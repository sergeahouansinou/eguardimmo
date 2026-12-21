import '../../../core/display/list_display_options.dart';
import '../models/agency_intervention.dart';
import '../models/portfolio.dart';
import '../models/unpaid_item.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

int _optionalDate(DateTime? a, DateTime? b, {required bool emptyFirst}) {
  if (a == null || b == null) {
    if (a == b) return 0;
    return (a == null) == emptyFirst ? -1 : 1;
  }
  return a.compareTo(b);
}

int _priorityRank(InterventionPriority priority) => switch (priority) {
  InterventionPriority.urgent => 0,
  InterventionPriority.normal => 1,
  InterventionPriority.low => 2,
};

final unpaidDisplay = ListDisplaySpec<UnpaidItem>(
  screenId: 'agence.impayes',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'retard',
      label: 'Retard',
      compare: (a, b) => a.daysOverdue.compareTo(b.daysOverdue),
      ascendingLabel: 'Du moins en retard au plus en retard',
      descendingLabel: 'Du plus en retard au moins en retard',
    ),
    SortOption(
      id: 'montant',
      label: 'Reste dû',
      compare: (a, b) => a.outstanding.minor.compareTo(b.outstanding.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.dueDate.compareTo(b.dueDate),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.partyName, b.partyName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in UnpaidStatus.values)
          FilterChoice(value: status.name, label: status.label),
      ],
      matches: (item, value) => item.status.name == value,
    ),
    FilterOption(
      id: 'type',
      label: 'Nature',
      choices: [
        for (final kind in UnpaidKind.values)
          FilterChoice(value: kind.name, label: kind.label),
      ],
      matches: (item, value) => item.kind.name == value,
    ),
    FilterOption(
      id: 'dossier',
      label: 'Recouvrement',
      choices: const [
        FilterChoice(value: 'avec', label: 'Dossier ouvert'),
        FilterChoice(value: 'sans', label: 'Sans dossier'),
      ],
      matches: (item, value) => (item.caseId != null) == (value == 'avec'),
    ),
  ],
  searchText: (item) => [
    item.partyName,
    item.reference,
    item.leaseReference,
    item.caseNumber,
  ],
  searchHint: 'Locataire, bail, dossier',
);

final interventionsDisplay = ListDisplaySpec<AgencyIntervention>(
  screenId: 'agence.interventions',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'signalement',
      label: 'Signalement',
      compare: (a, b) => a.reportedOn.compareTo(b.reportedOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'priorite',
      label: 'Priorité',
      compare: (a, b) =>
          _priorityRank(b.priority).compareTo(_priorityRank(a.priority)),
      ascendingLabel: 'Les moins urgentes d’abord',
      descendingLabel: 'Les plus urgentes d’abord',
    ),
    SortOption(
      id: 'echeance',
      label: 'À réaliser avant',
      compare: (a, b) => _optionalDate(a.dueOn, b.dueOn, emptyFirst: false),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
    SortOption(
      id: 'bien',
      label: 'Bien',
      compare: (a, b) => _text(a.unitLabel, b.unitLabel),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'priorite',
      label: 'Priorité',
      choices: [
        for (final priority in InterventionPriority.values)
          FilterChoice(value: priority.name, label: priority.label),
      ],
      matches: (item, value) => item.priority.name == value,
    ),
    FilterOption(
      id: 'origine',
      label: 'Origine',
      choices: const [
        FilterChoice(value: 'locataire', label: 'Signalées par le locataire'),
        FilterChoice(value: 'agence', label: 'Créées par l’agence'),
      ],
      matches: (item, value) => item.reportedByTenant == (value == 'locataire'),
    ),
    FilterOption(
      id: 'prestataire',
      label: 'Prestataire',
      choices: const [
        FilterChoice(value: 'avec', label: 'Assignée'),
        FilterChoice(value: 'sans', label: 'Sans prestataire'),
      ],
      matches: (item, value) =>
          (item.supplierName != null) == (value == 'avec'),
    ),
  ],
  searchText: (item) => [
    item.title,
    item.reference,
    item.unitLabel,
    item.supplierName,
    item.mandantName,
  ],
  searchHint: 'Titre, bien, prestataire',
);

final propertiesDisplay = ListDisplaySpec<AgencyProperty>(
  screenId: 'agence.biens',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'lots',
      label: 'Lots actifs',
      compare: (a, b) => a.activeUnits.compareTo(b.activeUnits),
      ascendingLabel: 'Du moins au plus de lots',
      descendingLabel: 'Du plus au moins de lots',
    ),
    SortOption(
      id: 'ville',
      label: 'Ville',
      compare: (a, b) => _text(a.address.city, b.address.city),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'type',
      label: 'Type de bien',
      choices: [
        for (final kind in PropertyKind.values)
          FilterChoice(value: kind.name, label: kind.label),
      ],
      matches: (item, value) => item.kind.name == value,
    ),
  ],
  searchText: (item) => [item.name, item.address.oneLine],
  searchHint: 'Nom, adresse',
);

final leasesDisplay = ListDisplaySpec<AgencyLease>(
  screenId: 'agence.baux',
  sorts: [
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) =>
          _text(a.tenantNames.firstOrNull, b.tenantNames.firstOrNull),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'debut',
      label: 'Début',
      compare: (a, b) => a.startsOn.compareTo(b.startsOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'fin',
      label: 'Fin',
      compare: (a, b) => _optionalDate(a.endDate, b.endDate, emptyFirst: false),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
  ],
  filters: [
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
  searchText: (item) => [...item.tenantNames, item.reference, item.unitLabel],
  searchHint: 'Locataire, bail, bien',
);
