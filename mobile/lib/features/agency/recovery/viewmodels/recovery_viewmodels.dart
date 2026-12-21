import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/aged_balance.dart';
import '../models/debt_row.dart';
import '../models/debtor_account.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';
import '../services/recovery_service.dart';

class DebtBookViewModel(
  final RecoveryService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<DebtBook> with IdempotentWrites<DebtBook> {
  DebtTab _tab = DebtTab.current;
  List<ReminderResult> lastResults = const [];

  DebtTab get tab => _tab;

  Future<void> select(DebtTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    return load(keepPrevious: false);
  }

  @override
  Future<DebtBook> fetch() => _service.debts(organization, _tab);

  Future<WriteResult> remindAll(List<DebtRow> rows) {
    lastResults = const [];
    final targets = [
      for (final row in rows)
        ReminderTarget(leaseId: row.leaseId, partyId: row.partyId),
    ];
    return write('remind-all|${targets.map((t) => t.leaseId).join(',')}', (
      key,
    ) async {
      lastResults = await _service.sendReminders(
        organization,
        targets,
        idempotencyKey: key,
      );
      await load();
    });
  }
}

class CasesViewModel(
  final RecoveryService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<RecoveryCase>> {
  @override
  Future<List<RecoveryCase>> fetch() => _service.cases(organization);
}

class AgedBalanceViewModel(
  final RecoveryService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<AgedBalance> {
  @override
  Future<AgedBalance> fetch() => _service.agedBalance(organization);
}

class const CaseDetail({
  required final RecoveryCase recoveryCase,
  required final List<RecoveryAct> acts,
  required final List<Bundle> bundles,
}) {}

class CaseDetailViewModel(
  final RecoveryService _service,
  final String organization,
  final String caseId, {
  super.logger,
}) extends AsyncViewModel<CaseDetail> with IdempotentWrites<CaseDetail> {
  @override
  Future<CaseDetail> fetch() async {
    final caseLoad = _service.recoveryCase(organization, caseId);
    final actsLoad = _service.acts(organization, caseId);
    await Future.wait<Object?>([caseLoad, actsLoad]);
    final recoveryCase = await caseLoad;
    final acts = await actsLoad;
    final bundles = await Future.wait([
      for (final ref in recoveryCase.bundles)
        _service.bundle(organization, ref.id),
    ]);
    return CaseDetail(
      recoveryCase: recoveryCase,
      acts: acts..sort((a, b) => b.performedOn.compareTo(a.performedOn)),
      bundles: bundles,
    );
  }

  String bundlePath(Bundle bundle) =>
      _service.bundleDownloadPath(organization, bundle.id);

  Future<WriteResult> addAct({
    required ActType type,
    required String day,
    String note = '',
    String reference = '',
  }) => write('act|${type.key}|$day|$note|$reference', (key) async {
    await _service.addAct(
      organization,
      caseId,
      type: type,
      day: day,
      note: note,
      reference: reference,
      idempotencyKey: key,
    );
    await load();
  });

  Future<WriteResult> changeStatus(CaseStatus status, String reason) => write(
    'status|${status.key}|$reason',
    (_) async {
      await _service.changeStatus(organization, caseId, status, reason: reason);
      await load();
    },
  );

  Future<WriteResult> removeItem(CaseItem item) =>
      write('remove|${item.id}', (_) async {
        await _service.removeItem(organization, caseId, item.id);
        await load();
      });

  Future<List<Receivable>> candidates(RecoveryCase current) async {
    final account = await _service.debtorAccount(
      organization,
      current.debtorId,
    );
    final taken = {for (final item in current.openItems) item.itemId};
    final lease = account.leases
        .where((lease) => lease.row.leaseId == current.leaseId)
        .firstOrNull;
    return [
      for (final receivable in lease?.receivables ?? const <Receivable>[])
        if (!taken.contains(receivable.itemId)) receivable,
    ];
  }

  Future<WriteResult> addItems(ReceivableSelection selection) => write(
    'add|${selection.installmentIds.join(',')}|${selection.invoiceIds.join(',')}',
    (_) async {
      await _service.addItems(organization, caseId, selection);
      await load();
    },
  );

  Future<WriteResult> generateBundle() =>
      write('bundle|${DateTime.now().millisecondsSinceEpoch}', (_) async {
        await _service.generateBundle(organization, caseId);
        await load();
      });

  Future<WriteResult> transmit(
    Bundle bundle, {
    required String recipientPartyId,
    int? validDays,
  }) => write('transmit|${bundle.id}|$recipientPartyId|$validDays', (_) async {
    await _service.transmit(
      organization,
      bundle.id,
      recipientPartyId: recipientPartyId,
      validDays: validDays,
    );
    await load();
  });

  Future<WriteResult> revoke(Transmission transmission) =>
      write('revoke|${transmission.id}', (_) async {
        await _service.revokeTransmission(organization, transmission.id);
        await load();
      });

  Future<WriteResult> resend(Transmission transmission) =>
      write('resend|${transmission.id}', (_) async {
        await _service.resendTransmission(organization, transmission.id);
        await load();
      });
}

/// Ouverture d'un dossier : la dette détaillée du locataire sert à choisir
/// les créances du bail, parmi celles qui ne sont pas déjà en dossier.
class OpenCaseViewModel(
  final RecoveryService _service,
  final String organization,
  final String partyId,
  final String leaseId, {
  super.logger,
}) extends AsyncViewModel<DebtorLease> with IdempotentWrites<DebtorLease> {
  String? openedCaseId;

  @override
  Future<DebtorLease> fetch() async {
    final account = await _service.debtorAccount(organization, partyId);
    return account.leases.firstWhere(
      (lease) => lease.row.leaseId == leaseId,
      orElse: () => throw const ApiException(
        statusCode: 404,
        message: 'Ce bail ne figure plus dans la dette du locataire.',
      ),
    );
  }

  Future<WriteResult> open(ReceivableSelection selection) {
    openedCaseId = null;
    return write(
      'open|$leaseId|${selection.installmentIds.join(',')}|${selection.invoiceIds.join(',')}',
      (_) async {
        final created = await _service.openCase(
          organization,
          leaseId: leaseId,
          partyId: partyId,
          selection: selection,
        );
        openedCaseId = created.id;
      },
    );
  }
}
