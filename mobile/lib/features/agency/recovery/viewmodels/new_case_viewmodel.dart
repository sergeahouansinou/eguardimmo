import '../../../../core/models/money.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/debtor_account.dart';
import '../models/openable_debt.dart';
import '../models/recovery_case.dart';
import '../services/recovery_service.dart';

/// Ouverture d'un dossier : on choisit un locataire, puis ses créances
/// impayées. Un dossier ne porte que les créances d'un seul bail.
class NewCaseViewModel(
  final RecoveryService _service,
  final String organization, {
  final String? initialLeaseId,
  super.logger,
}) extends AsyncViewModel<DebtorAccount?>
    with IdempotentWrites<DebtorAccount?> {
  String? _partyId;
  String? _partyName;
  bool _tried = false;
  bool _applyInitial = true;
  Set<String> _chosen = {};
  RecoveryCase? opened;

  String? get partyId => _partyId;

  String? get partyName => _partyName;

  bool get hasTenant => _partyId != null;

  bool get missingChoice => _tried && _chosen.isEmpty;

  List<OpenableDebt> get debts {
    final account = state.dataOrNull;
    if (account == null) return const [];
    return [
      for (final lease in account.leases)
        for (final receivable in lease.receivables)
          OpenableDebt(
            receivable: receivable,
            leaseId: lease.row.leaseId,
            leaseReference: lease.row.leaseReference,
            caseNumber: _caseNumber(lease),
          ),
    ];
  }

  bool get severalLeases => (state.dataOrNull?.leases.length ?? 0) > 1;

  String? get chosenLeaseId => [
    for (final debt in debts)
      if (_chosen.contains(debt.id)) debt.leaseId,
  ].firstOrNull;

  bool isChosen(OpenableDebt debt) => _chosen.contains(debt.id);

  bool isLocked(OpenableDebt debt) =>
      debt.inCase || (chosenLeaseId != null && chosenLeaseId != debt.leaseId);

  List<OpenableDebt> get selection => [
    for (final debt in debts)
      if (_chosen.contains(debt.id)) debt,
  ];

  Money? get total {
    final picked = selection;
    if (picked.isEmpty) return null;
    return Money(
      picked.fold<int>(0, (sum, d) => sum + d.receivable.outstanding.minor),
      picked.first.receivable.outstanding.currency,
    );
  }

  static String? _caseNumber(DebtorLease lease) {
    final ref = lease.row.recoveryCase;
    final active =
        ref != null && ref.closedOn == null && (ref.status?.isActive ?? true);
    return active ? ref.number : null;
  }

  void selectTenant(String partyId, String name) {
    _partyId = partyId;
    _partyName = name;
    bind(partyId);
    notifySafely();
  }

  void preselect(String partyId) {
    _partyId = partyId;
    bind(partyId);
  }

  void clearTenant() {
    _partyId = null;
    _partyName = null;
    bind(null);
    notifySafely();
  }

  void toggle(OpenableDebt debt) {
    if (isLocked(debt)) return;
    _chosen = _chosen.contains(debt.id)
        ? {
            for (final id in _chosen)
              if (id != debt.id) id,
          }
        : {..._chosen, debt.id};
    notifySafely();
  }

  @override
  void resetForKeyChange() {
    _chosen = {};
    _tried = false;
    opened = null;
  }

  @override
  Future<DebtorAccount?> fetch() async {
    final id = _partyId;
    if (id == null) return null;
    final account = await _service.debtorAccount(organization, id);
    _partyName = account.partyName;
    if (_applyInitial && initialLeaseId != null) {
      _applyInitial = false;
      _chosen = {
        for (final lease in account.leases)
          if (lease.row.leaseId == initialLeaseId && _caseNumber(lease) == null)
            for (final receivable in lease.receivables) receivable.itemId,
      };
    }
    return account;
  }

  Future<WriteResult> open() {
    _tried = true;
    notifySafely();
    final leaseId = chosenLeaseId;
    final partyId = _partyId;
    if (leaseId == null || partyId == null) {
      return Future.value(const WriteIgnored());
    }
    final picked = selection;
    final ids = [for (final debt in picked) debt.id];
    return write('open|$leaseId|${ids.join(',')}', (_) async {
      opened = await _service.openCase(
        organization,
        leaseId: leaseId,
        partyId: partyId,
        selection: ReceivableSelection(
          installmentIds: [
            for (final debt in picked)
              if (!debt.receivable.isInvoice) debt.id,
          ],
          invoiceIds: [
            for (final debt in picked)
              if (debt.receivable.isInvoice) debt.id,
          ],
        ),
      );
    });
  }
}
