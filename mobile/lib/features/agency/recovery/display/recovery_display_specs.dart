import '../../../../core/display/list_display_options.dart';
import '../models/debt_row.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

final debtsDisplay = ListDisplaySpec<DebtRow>(
  screenId: 'agence.recouvrement.dettes',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'retard',
      label: 'Retard',
      compare: (a, b) => (a.daysOverdue ?? -1).compareTo(b.daysOverdue ?? -1),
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
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.partyName, b.partyName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'relance',
      label: 'Relances',
      compare: (a, b) => a.remindersCount.compareTo(b.remindersCount),
      ascendingLabel: 'Les moins relancés d’abord',
      descendingLabel: 'Les plus relancés d’abord',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etape',
      label: 'Prochaine étape',
      choices: [
        for (final step in NextStep.values)
          FilterChoice(value: step.key, label: step.label),
      ],
      matches: (item, value) => item.nextStep?.key == value,
    ),
    FilterOption(
      id: 'compte',
      label: 'Compte locataire',
      choices: const [
        FilterChoice(value: 'avec', label: 'Avec compte (relance possible)'),
        FilterChoice(value: 'sans', label: 'Sans compte'),
      ],
      matches: (item, value) => item.hasAccount == (value == 'avec'),
    ),
    FilterOption(
      id: 'dossier',
      label: 'Dossier',
      choices: const [
        FilterChoice(value: 'avec', label: 'Dossier ouvert'),
        FilterChoice(value: 'sans', label: 'Sans dossier'),
      ],
      matches: (item, value) =>
          (item.recoveryCase != null) == (value == 'avec'),
    ),
  ],
  searchText: (item) => [
    item.partyName,
    item.leaseReference,
    item.unit?.label,
    item.mandantName,
    item.recoveryCase?.number,
  ],
  searchHint: 'Locataire, bail, bien, dossier',
);

final casesDisplay = ListDisplaySpec<RecoveryCase>(
  screenId: 'agence.recouvrement.dossiers',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'ouverture',
      label: 'Ouverture',
      compare: (a, b) => a.openedOn.compareTo(b.openedOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'montant',
      label: 'Reste dû',
      compare: (a, b) => a.outstanding.minor.compareTo(b.outstanding.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'debiteur',
      label: 'Débiteur',
      compare: (a, b) => _text(a.debtorName, b.debtorName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in CaseStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (item, value) => item.status.key == value,
    ),
  ],
  searchText: (item) => [item.number, item.debtorName, item.leaseReference],
  searchHint: 'Dossier, débiteur, bail',
);
