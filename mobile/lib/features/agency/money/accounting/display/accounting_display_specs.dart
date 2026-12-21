import '../../../../../core/display/list_display_options.dart';
import '../models/accounting_labels.dart';
import '../models/journal_entry.dart';
import '../models/journal_line.dart';
import '../viewmodels/trial_balance_viewmodel.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

final balanceDisplay = ListDisplaySpec<BalanceRow>(
  screenId: 'compta.balance',
  sorts: [
    SortOption(
      id: 'code',
      label: 'Code du compte',
      compare: (a, b) => _text(a.account.code, b.account.code),
      ascendingLabel: 'Du plus petit code au plus grand',
      descendingLabel: 'Du plus grand code au plus petit',
    ),
    SortOption(
      id: 'solde',
      label: 'Solde final',
      compare: (a, b) =>
          a.movement.closing.minor.compareTo(b.movement.closing.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'debit',
      label: 'Débit',
      compare: (a, b) =>
          a.movement.debit.minor.compareTo(b.movement.debit.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'credit',
      label: 'Crédit',
      compare: (a, b) =>
          a.movement.credit.minor.compareTo(b.movement.credit.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
  ],
  searchText: (row) => [
    row.account.code,
    row.account.label,
    AccountingLabels.accountRole(row.account.role),
  ],
  searchHint: 'Code ou nom du compte',
);

final entriesDisplay = ListDisplaySpec<JournalEntry>(
  screenId: 'compta.ecritures',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.entryDate.compareTo(b.entryDate),
      ascendingLabel: 'Des plus anciennes aux plus récentes',
      descendingLabel: 'Des plus récentes aux plus anciennes',
    ),
    SortOption(
      id: 'piece',
      label: 'Pièce',
      compare: (a, b) => a.reference.compareTo(b.reference),
      ascendingLabel: 'Numéro croissant',
      descendingLabel: 'Numéro décroissant',
    ),
    SortOption(
      id: 'libelle',
      label: 'Libellé',
      compare: (a, b) => _text(a.label, b.label),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'contre',
      label: 'Nature',
      choices: const [
        FilterChoice(value: 'courante', label: 'Écritures courantes'),
        FilterChoice(value: 'contre', label: 'Contre-passations'),
      ],
      matches: (entry, value) => entry.isReversal == (value == 'contre'),
    ),
  ],
  searchText: (entry) => [
    entry.label,
    entry.reference,
    AccountingLabels.source(entry.sourceType),
  ],
  searchHint: 'Libellé ou pièce',
);

final linesDisplay = ListDisplaySpec<JournalLine>(
  screenId: 'compta.lignes',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.date.compareTo(b.date),
      ascendingLabel: 'Des plus anciennes aux plus récentes',
      descendingLabel: 'Des plus récentes aux plus anciennes',
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.amount.minor.compareTo(b.amount.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'compte',
      label: 'Compte',
      compare: (a, b) => _text(a.account.code, b.account.code),
      ascendingLabel: 'Du plus petit code au plus grand',
      descendingLabel: 'Du plus grand code au plus petit',
    ),
  ],
  searchText: (line) => [
    line.label,
    line.reference,
    line.account.title,
    line.party?.name,
  ],
  searchHint: 'Libellé, pièce, compte ou tiers',
);

final leaseLinesDisplay = ListDisplaySpec<JournalLine>(
  screenId: 'compta.bail',
  defaultAscending: false,
  sorts: linesDisplay.sorts.take(2).toList(),
  searchText: linesDisplay.searchText,
  searchHint: linesDisplay.searchHint,
);
