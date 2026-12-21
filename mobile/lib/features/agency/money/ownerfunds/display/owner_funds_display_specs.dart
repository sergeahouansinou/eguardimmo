import '../../../../../core/display/list_display_options.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_batch.dart';
import '../models/payouts_overview.dart';
import '../models/rows.dart';
import '../models/trust.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

int _optionalDate(DateTime? a, DateTime? b) {
  if (a == null || b == null) {
    if (a == b) return 0;
    return a == null ? -1 : 1;
  }
  return a.compareTo(b);
}

const _recentFirst = 'Du plus récent au plus ancien';
const _oldestFirst = 'Du plus ancien au plus récent';
const _fromA = 'De A à Z';
const _fromZ = 'De Z à A';
const _smallest = 'Du plus petit au plus grand';
const _biggest = 'Du plus grand au plus petit';

final payoutLinesDisplay = ListDisplaySpec<PayoutLine>(
  screenId: 'agence.reversements.a_reverser',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'net',
      label: 'Net à reverser',
      compare: (a, b) => a.account.net.minor.compareTo(b.account.net.minor),
      ascendingLabel: _smallest,
      descendingLabel: _biggest,
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: _fromA,
      descendingLabel: _fromZ,
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: const [
        FilterChoice(value: 'ok', label: 'Reversibles'),
        FilterChoice(value: 'bloque', label: 'Bloqués'),
      ],
      matches: (line, value) => line.account.isReversible == (value == 'ok'),
    ),
  ],
  searchText: (line) => [line.name, line.account.bankLast4],
  searchHint: 'Mandant, compte',
);

final batchesDisplay = ListDisplaySpec<PayoutBatch>(
  screenId: 'agence.reversements.lots',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'creation',
      label: 'Création',
      compare: (a, b) => _optionalDate(a.createdAt, b.createdAt),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'numero',
      label: 'Numéro',
      compare: (a, b) => _text(a.number ?? '', b.number ?? ''),
      ascendingLabel: 'Croissant',
      descendingLabel: 'Décroissant',
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in BatchStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (batch, value) => batch.status.key == value,
    ),
  ],
  searchText: (batch) => [batch.number],
  searchHint: 'Numéro de lot',
);

final historyDisplay = ListDisplaySpec<PayoutHistoryEntry>(
  screenId: 'agence.reversements.historique',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date du virement',
      compare: (a, b) => _optionalDate(a.executedOn, b.executedOn),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.net.minor.compareTo(b.net.minor),
      ascendingLabel: _smallest,
      descendingLabel: _biggest,
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.mandant.name, b.mandant.name),
      ascendingLabel: _fromA,
      descendingLabel: _fromZ,
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: const [
        FilterChoice(value: 'paid', label: 'Reversés'),
        FilterChoice(value: 'returned', label: 'Retours bancaires'),
      ],
      matches: (entry, value) => entry.status.key == value,
    ),
  ],
  searchText: (entry) => [
    entry.mandant.name,
    entry.batchNumber,
    entry.bankReference,
  ],
  searchHint: 'Mandant, lot, référence',
);

final holdsDisplay = ListDisplaySpec<HoldRow>(
  screenId: 'agence.retenues',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'pose',
      label: 'Pose',
      compare: (a, b) => _optionalDate(a.hold.createdAt, b.hold.createdAt),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: _fromA,
      descendingLabel: _fromZ,
    ),
  ],
  filters: [
    FilterOption(
      id: 'nature',
      label: 'Nature',
      choices: [
        for (final kind in HoldKind.values)
          FilterChoice(value: kind.key, label: kind.label),
      ],
      matches: (row, value) => row.hold.kind.key == value,
    ),
    FilterOption(
      id: 'motif',
      label: 'Motif',
      choices: [
        for (final reason in HoldReason.values)
          FilterChoice(value: reason.key, label: reason.label),
      ],
      matches: (row, value) => row.hold.reason.key == value,
    ),
  ],
  searchText: (row) => [row.name, row.hold.comment],
  searchHint: 'Mandant, commentaire',
);

final feesDisplay = ListDisplaySpec<FeeRow>(
  screenId: 'agence.honoraires',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'mois',
      label: 'Mois',
      compare: (a, b) => a.fee.month.compareTo(b.fee.month),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Honoraires TTC',
      compare: (a, b) => a.fee.total.minor.compareTo(b.fee.total.minor),
      ascendingLabel: _smallest,
      descendingLabel: _biggest,
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: _fromA,
      descendingLabel: _fromZ,
    ),
  ],
  filters: [
    FilterOption(
      id: 'nature',
      label: 'Barème',
      choices: [
        for (final kind in FeeKind.values)
          FilterChoice(value: kind.key, label: kind.label),
      ],
      matches: (row, value) => row.fee.kind.key == value,
    ),
  ],
  searchText: (row) => [row.name],
  searchHint: 'Mandant',
);

final depositsDisplay = ListDisplaySpec<TrustDeposit>(
  screenId: 'agence.fonds.apports',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date',
      compare: (a, b) => a.executedOn.compareTo(b.executedOn),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.amount.minor.compareTo(b.amount.minor),
      ascendingLabel: _smallest,
      descendingLabel: _biggest,
    ),
  ],
  filters: [
    FilterOption(
      id: 'statut',
      label: 'Statut',
      choices: [
        for (final status in DepositStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (deposit, value) => deposit.status.key == value,
    ),
  ],
  searchText: (deposit) => [deposit.bankReference],
  searchHint: 'Référence bancaire',
);

final requestsDisplay = ListDisplaySpec<RequestRow>(
  screenId: 'agence.comptes_reversement',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'demande',
      label: 'Date de la demande',
      compare: (a, b) =>
          _optionalDate(a.request.createdAt, b.request.createdAt),
      ascendingLabel: _oldestFirst,
      descendingLabel: _recentFirst,
    ),
    SortOption(
      id: 'mandant',
      label: 'Mandant',
      compare: (a, b) => _text(a.name, b.name),
      ascendingLabel: _fromA,
      descendingLabel: _fromZ,
    ),
  ],
  searchText: (row) => [
    row.name,
    row.request.holderName,
    row.request.bankLast4,
  ],
  searchHint: 'Mandant, titulaire, compte',
);
