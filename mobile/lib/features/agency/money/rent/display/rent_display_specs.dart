import '../../../../../core/display/list_display_options.dart';
import '../models/rent_enums.dart';
import '../models/rent_overview.dart';
import '../models/rent_receipt.dart';
import '../models/rent_rows.dart';

int _text(String? a, String? b) =>
    (a ?? '').toLowerCase().compareTo((b ?? '').toLowerCase());

const _oldestFirst = 'Du plus ancien au plus récent';
const _newestFirst = 'Du plus récent au plus ancien';
const _smallestFirst = 'Du plus petit au plus grand';
const _largestFirst = 'Du plus grand au plus petit';

final overviewDisplay = ListDisplaySpec<OverviewRow>(
  screenId: 'argent.loyers',
  sorts: [
    SortOption(
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.dueDate.compareTo(b.dueDate),
      ascendingLabel: _oldestFirst,
      descendingLabel: _newestFirst,
    ),
    SortOption(
      id: 'reste',
      label: 'Reste dû',
      compare: (a, b) => a.outstanding.minor.compareTo(b.outstanding.minor),
      ascendingLabel: _smallestFirst,
      descendingLabel: _largestFirst,
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenantName, b.tenantName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (row) => [row.tenantName, row.leaseReference, row.unitLabel],
  searchHint: 'Locataire, bail, bien',
);

final installmentsDisplay = ListDisplaySpec<InstallmentRow>(
  screenId: 'argent.echeances',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'echeance',
      label: 'Échéance',
      compare: (a, b) => a.installment.dueDate.compareTo(b.installment.dueDate),
      ascendingLabel: _oldestFirst,
      descendingLabel: _newestFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Montant total',
      compare: (a, b) =>
          a.installment.total.minor.compareTo(b.installment.total.minor),
      ascendingLabel: _smallestFirst,
      descendingLabel: _largestFirst,
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenant, b.tenant),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  searchText: (row) => [
    row.tenant,
    row.installment.leaseReference,
    row.unit,
    row.installment.notice?.number,
    row.installment.receipt?.number,
  ],
  searchHint: 'Locataire, bail, bien, référence',
);

final paymentsDisplay = ListDisplaySpec<PaymentRow>(
  screenId: 'argent.encaissements',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date de réception',
      compare: (a, b) => a.payment.receivedOn.compareTo(b.payment.receivedOn),
      ascendingLabel: _oldestFirst,
      descendingLabel: _newestFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) =>
          a.payment.amount.minor.compareTo(b.payment.amount.minor),
      ascendingLabel: _smallestFirst,
      descendingLabel: _largestFirst,
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenant, b.tenant),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'moyen',
      label: 'Moyen de paiement',
      choices: [
        for (final method in PaymentMethod.values)
          FilterChoice(value: method.key, label: method.label),
      ],
      matches: (row, value) => row.payment.method.key == value,
    ),
  ],
  searchText: (row) => [
    row.tenant,
    row.leaseReference,
    row.unit,
    row.payment.reference,
    row.payment.note,
  ],
  searchHint: 'Locataire, bail, référence',
);

final receiptsDisplay = ListDisplaySpec<RentReceipt>(
  screenId: 'argent.quittances',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'emission',
      label: 'Date d’émission',
      compare: (a, b) => a.issuedOn.compareTo(b.issuedOn),
      ascendingLabel: _oldestFirst,
      descendingLabel: _newestFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.total.minor.compareTo(b.total.minor),
      ascendingLabel: _smallestFirst,
      descendingLabel: _largestFirst,
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenantLabel, b.tenantLabel),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: const [
        FilterChoice(value: 'valide', label: 'Valides'),
        FilterChoice(value: 'annulee', label: 'Annulées'),
      ],
      matches: (receipt, value) => receipt.isVoid == (value == 'annulee'),
    ),
  ],
  searchText: (receipt) => [
    receipt.number,
    receipt.tenantLabel,
    receipt.leaseReference,
    receipt.unitLabel,
  ],
  searchHint: 'Locataire, numéro, bail',
);
