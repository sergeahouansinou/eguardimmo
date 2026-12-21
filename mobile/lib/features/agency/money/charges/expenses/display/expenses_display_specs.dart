import '../../../../../../core/display/list_display_options.dart';
import '../models/expense.dart';
import '../models/expense_overview.dart';

final expenseRowsDisplay = ListDisplaySpec<ExpenseRow>(
  screenId: 'argent.depenses',
  defaultAscending: false,
  searchHint: 'Fournisseur, référence, bien…',
  searchText: (row) => [
    row.supplierName,
    row.reference,
    row.propertyName,
    row.unitReference,
    row.categoryLabel,
    row.interventionTitle,
  ],
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.date.compareTo(b.date),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.amount.minor.compareTo(b.amount.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
    SortOption(
      id: 'fournisseur',
      label: 'Fournisseur',
      compare: (a, b) => (a.supplierName ?? '').toLowerCase().compareTo(
        (b.supplierName ?? '').toLowerCase(),
      ),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
);

final expenseRegisterDisplay = ListDisplaySpec<Expense>(
  screenId: 'argent.depenses.registre',
  defaultAscending: false,
  searchHint: 'Fournisseur, référence…',
  searchText: (expense) => [expense.payeeLabel, expense.reference],
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date de la pièce',
      compare: (a, b) => a.documentOn.compareTo(b.documentOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.totalGross.minor.compareTo(b.totalGross.minor),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
  ],
);
