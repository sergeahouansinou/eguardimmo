import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../recovery/models/debt_row.dart';
import '../../recovery/models/debtor_account.dart';
import '../../recovery/models/recovery_case.dart';
import '../../recovery/services/recovery_service.dart';
import '../models/tenancy.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_input.dart';
import '../models/tenant_party.dart';
import '../models/tenant_rent.dart';
import '../models/tenant_summary.dart';
import '../services/tenants_service.dart';

class TenantsViewModel(
  final TenantsService _service,
  final RecoveryService _recovery,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<TenantSummary>> {
  @override
  Future<List<TenantSummary>> fetch() async =>
      _service.list(organization, await _recovery.debtorsByParty(organization));
}

class TenantDetailViewModel(
  final TenantsService _service,
  final RecoveryService _recovery,
  final String organization,
  final String partyId, {
  super.logger,
}) extends AsyncViewModel<TenantDetail> with IdempotentWrites<TenantDetail> {
  ReminderResult? lastReminder;

  @override
  Future<TenantDetail> fetch() async {
    final profileLoad = _service.profile(organization, partyId);
    final tenanciesLoad = _service.tenancies(organization, partyId);
    final accessLoad = _service.access(organization, partyId);
    final accountLoad = _account();
    await Future.wait<Object?>([
      profileLoad,
      tenanciesLoad,
      accessLoad,
      accountLoad,
    ]);
    final profile = await profileLoad;
    final tenancies = await tenanciesLoad;
    final access = await accessLoad;
    final account = await accountLoad;
    final tenantLines = [
      for (final line in tenancies)
        if (line.role == LeaseRole.tenant) line,
    ];
    final ownLeases = await Future.wait([
      for (final line in tenantLines) _lease(line),
    ]);
    final installments = await Future.wait([
      for (final line in tenantLines)
        _service.installments(organization, line.leaseId),
    ]);
    final payments = await Future.wait([
      for (final line in tenantLines)
        _service.payments(organization, line.leaseId),
    ]);
    return TenantDetail(
      profile: profile,
      leases: [
        ...ownLeases,
        for (final line in tenancies)
          if (line.role != LeaseRole.tenant) await _guaranteeLease(line),
      ],
      installments: installments.expand((list) => list).toList()
        ..sort((a, b) => b.dueDate.compareTo(a.dueDate)),
      payments: payments.expand((list) => list).toList()
        ..sort((a, b) => b.receivedOn.compareTo(a.receivedOn)),
      access: access,
      account: account,
    );
  }

  Future<DebtorAccount?> _account() async {
    try {
      return await _recovery.debtorAccount(organization, partyId);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<TenantLease> _lease(TenancyLine line) async {
    final partiesLoad = _service.leaseParties(organization, line.leaseId);
    final balanceLoad = _service.leaseBalance(organization, line.leaseId);
    await Future.wait<Object?>([partiesLoad, balanceLoad]);
    final balance = await balanceLoad;
    return TenantLease(
      line: line,
      parties: await partiesLoad,
      balance: balance.balance,
      overdue: balance.overdue,
    );
  }

  Future<TenantLease> _guaranteeLease(TenancyLine line) async => TenantLease(
    line: line,
    parties: await _service.leaseParties(organization, line.leaseId),
  );

  String noticePath(TenantInstallment installment) =>
      _service.noticePath(organization, installment.id);

  String receiptPath(DocumentRef receipt) =>
      _service.receiptPath(organization, receipt.id);

  Future<WriteResult> remind(DebtRow debt) {
    lastReminder = null;
    return write('remind|${debt.leaseId}|${debt.partyId}', (key) async {
      final results = await _recovery.sendReminders(organization, [
        ReminderTarget(leaseId: debt.leaseId, partyId: debt.partyId),
      ], idempotencyKey: key);
      lastReminder = results.firstOrNull;
      await load();
    });
  }

  Future<WriteResult> setArchived({required bool archived}) =>
      write('archive|$archived', (_) async {
        await _service.setArchived(organization, partyId, archived: archived);
        await load();
      });

  Future<WriteResult> inviteAccess(String email) =>
      write('invite|$email', (_) async {
        await _service.inviteAccess(organization, partyId, email: email);
        await load();
      });

  Future<WriteResult> revokeAccess() => write('revoke-access', (_) async {
    await _service.revokeAccess(organization, partyId);
    await load();
  });
}

class TenantFormViewModel(
  final TenantsService _service,
  final String organization,
  final String? partyId, {
  super.logger,
}) extends AsyncViewModel<TenantProfile?>
    with IdempotentWrites<TenantProfile?> {
  String? savedId;

  @override
  Future<TenantProfile?> fetch() async {
    final id = partyId;
    return id == null ? null : _service.profile(organization, id);
  }

  Future<WriteResult> save(TenantInput input, {bool allowDuplicate = false}) {
    final current = state.dataOrNull;
    savedId = null;
    return write(
      'save|${IdempotencyKey.generate()}',
      (_) async => savedId = current == null
          ? await _service.create(
              organization,
              input,
              allowDuplicate: allowDuplicate,
            )
          : await _update(current, input),
    );
  }

  Future<String> _update(TenantProfile current, TenantInput input) async {
    await _service.update(organization, current, input);
    return current.id;
  }
}
