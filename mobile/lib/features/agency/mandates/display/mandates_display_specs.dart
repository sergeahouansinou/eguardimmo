import '../../../../core/display/list_display_options.dart';
import '../models/mandant.dart';
import '../models/mandate.dart';
import '../models/mandate_enums.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

final mandatesDisplay = ListDisplaySpec<Mandate>(
  screenId: 'agence.mandats',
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
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.endDate.compareTo(b.endDate),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.mandant.displayName, b.mandant.displayName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'reference',
      label: 'Référence',
      compare: (a, b) => _text(a.reference, b.reference),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: const [
        FilterChoice(value: 'draft', label: 'Brouillon'),
        FilterChoice(value: 'active', label: 'Actif'),
        FilterChoice(value: 'suspended', label: 'Suspendu'),
        FilterChoice(value: 'ended', label: 'Terminé ou expiré'),
      ],
      matches: (item, value) => switch (value) {
        'ended' =>
          item.status == MandateStatus.terminated ||
              item.status == MandateStatus.expired,
        _ => item.status.key == value,
      },
    ),
    FilterOption(
      id: 'fin',
      label: 'Demande de fin',
      choices: const [
        FilterChoice(value: 'demandee', label: 'Fin demandée'),
        FilterChoice(value: 'aucune', label: 'Sans demande'),
      ],
      matches: (item, value) => item.hasEndRequest == (value == 'demandee'),
    ),
    FilterOption(
      id: 'renouvellement',
      label: 'Renouvellement',
      choices: const [
        FilterChoice(value: 'tacite', label: 'Tacite'),
        FilterChoice(value: 'expres', label: 'Exprès'),
      ],
      matches: (item, value) => item.tacitRenewal == (value == 'tacite'),
    ),
  ],
  searchText: (item) => [
    item.reference,
    item.mandant.displayName,
    item.typeLabel,
    for (final unit in item.units) unit.label,
  ],
  searchHint: 'Référence, mandant, bien',
);

final mandantsDisplay = ListDisplaySpec<MandantRow>(
  screenId: 'agence.mandants',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.mandant.displayName, b.mandant.displayName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'loyer',
      label: 'Loyers mensuels',
      compare: (a, b) => a.monthlyRent.minor.compareTo(b.monthlyRent.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'lots',
      label: 'Lots',
      compare: (a, b) => a.unitCount.compareTo(b.unitCount),
      ascendingLabel: 'Du moins au plus de lots',
      descendingLabel: 'Du plus au moins de lots',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'Mandat',
      choices: [
        for (final state in MandantState.values)
          FilterChoice(value: state.key, label: state.label),
      ],
      matches: (item, value) => item.state.key == value,
    ),
    FilterOption(
      id: 'type',
      label: 'Type de mandant',
      choices: [
        for (final type in const [
          'individual',
          'civil_company',
          'joint_ownership',
          'company',
        ])
          FilterChoice(value: type, label: mandantTypeLabel(type)),
      ],
      matches: (item, value) => item.mandant.type == value,
    ),
    FilterOption(
      id: 'impaye',
      label: 'Impayés',
      choices: const [
        FilterChoice(value: 'avec', label: 'Avec impayés'),
        FilterChoice(value: 'sans', label: 'Sans impayé'),
      ],
      matches: (item, value) =>
          (item.debt != null && !item.debt!.isZero) == (value == 'avec'),
    ),
  ],
  searchText: (item) => [
    item.mandant.displayName,
    item.mandant.email,
    item.mainMandateReference,
  ],
  searchHint: 'Nom, e-mail, mandat',
);
