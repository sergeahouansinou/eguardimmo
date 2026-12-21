import '../../../../../core/display/list_display_options.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/bank_reconciliation.dart';
import '../models/bank_rule.dart';
import '../models/bank_statement.dart';
import '../online/models/online_payment.dart';

final linesDisplay = ListDisplaySpec<BankLine>(
  screenId: 'banque.transactions',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.bookingDate.compareTo(b.bookingDate),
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
      id: 'tiers',
      label: 'Libellé',
      compare: (a, b) =>
          ListDisplaySpec.fold(a.title)
              .compareTo(ListDisplaySpec.fold(b.title)),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (line) => [
    line.title,
    line.label,
    line.bankReference,
    line.amount.text,
  ],
  searchHint: 'Libellé, tiers ou montant',
);

final statementsDisplay = ListDisplaySpec<BankStatement>(
  screenId: 'banque.releves',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'periode',
      label: 'Période',
      compare: (a, b) => a.periodTo.compareTo(b.periodTo),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'lignes',
      label: 'Lignes importées',
      compare: (a, b) => a.linesImported.compareTo(b.linesImported),
      ascendingLabel: 'Du moins au plus de lignes',
      descendingLabel: 'Du plus au moins de lignes',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: const [
        FilterChoice(value: 'actif', label: 'Importés'),
        FilterChoice(value: 'annule', label: 'Annulés'),
      ],
      matches: (statement, value) => statement.isVoid == (value == 'annule'),
    ),
  ],
  searchText: (statement) => [statement.reference, statement.sourceLabel],
  searchHint: 'Référence ou format',
);

final reconciliationsDisplay = ListDisplaySpec<BankReconciliation>(
  screenId: 'banque.rapprochements',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Arrêté',
      compare: (a, b) => a.asOf.compareTo(b.asOf),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'ecart',
      label: 'Écart non expliqué',
      compare: (a, b) => a.unexplainedDifference.minor.abs().compareTo(
        b.unexplainedDifference.minor.abs(),
      ),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: [
        for (final status in ReconciliationStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (item, value) => item.status.key == value,
    ),
  ],
);

final rulesDisplay = ListDisplaySpec<BankRule>(
  screenId: 'banque.regles',
  sorts: [
    SortOption(
      id: 'position',
      label: 'Ordre d’application',
      compare: (a, b) => a.position.compareTo(b.position),
    ),
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) =>
          ListDisplaySpec.fold(a.name).compareTo(ListDisplaySpec.fold(b.name)),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: const [
        FilterChoice(value: 'active', label: 'Actives'),
        FilterChoice(value: 'inactive', label: 'Désactivées'),
      ],
      matches: (rule, value) => rule.active == (value == 'active'),
    ),
  ],
  searchText: (rule) => [rule.name, rule.labelContains],
  searchHint: 'Nom ou libellé',
);

final onlinePaymentsDisplay = ListDisplaySpec<OnlinePayment>(
  screenId: 'banque.paiements-en-ligne',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.createdAt.compareTo(b.createdAt),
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
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) =>
          ListDisplaySpec.fold(a.tenantName ?? '')
              .compareTo(ListDisplaySpec.fold(b.tenantName ?? '')),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'moyen',
      label: 'Moyen',
      choices: const [
        FilterChoice(value: 'card', label: 'Carte bancaire'),
        FilterChoice(value: 'direct_debit', label: 'Prélèvement SEPA'),
      ],
      matches: (payment, value) => payment.method == value,
    ),
  ],
  searchText: (payment) => [
    payment.tenantName,
    payment.leaseReference,
    payment.propertyName,
    payment.unitReference,
  ],
  searchHint: 'Locataire, bail ou bien',
);
