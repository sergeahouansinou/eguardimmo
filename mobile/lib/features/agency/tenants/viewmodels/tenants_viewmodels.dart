import '../../../../core/services/api_exception.dart';
import '../../../../core/services/attachment_picker.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../documents/models/document_file_rules.dart';
import '../../documents/models/library_document.dart';
import '../../recovery/models/debt_row.dart';
import '../../recovery/models/debtor_account.dart';
import '../../recovery/models/recovery_case.dart';
import '../../recovery/services/recovery_service.dart';
import '../models/tenancy.dart';
import '../models/tenant_detail.dart';
import '../models/tenant_rent.dart';
import '../services/tenant_documents_service.dart';
import '../services/tenants_service.dart';

class TenantDetailViewModel(
  final TenantsService _service,
  final RecoveryService _recovery,
  final TenantDocumentsService _documents,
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
    final documentsLoad = _documentList();
    final currencyLoad = _service.currency(organization);
    await Future.wait<Object?>([
      profileLoad,
      tenanciesLoad,
      accessLoad,
      accountLoad,
      documentsLoad,
      currencyLoad,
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
      currency: await currencyLoad,
      account: account,
      documents: await documentsLoad,
    );
  }

  Future<DebtorAccount?> _account() async {
    try {
      return await _recovery.debtorAccount(organization, partyId);
    } on ApiException catch (error) {
      if (error.statusCode == 404 ||
          error.isForbidden ||
          error.statusCode == 402) {
        return null;
      }
      rethrow;
    }
  }

  Future<List<LibraryDocument>?> _documentList() async {
    try {
      return await _documents.list(organization, partyId);
    } on ApiException catch (error) {
      if (error.isForbidden || error.statusCode == 402) return null;
      rethrow;
    }
  }

  Future<TenantLease> _lease(TenancyLine line) async {
    final detailLoad = _service.leaseDetail(organization, line.leaseId);
    final balanceLoad = _service.leaseBalance(organization, line.leaseId);
    await Future.wait<Object?>([detailLoad, balanceLoad]);
    final balance = await balanceLoad;
    final detail = await detailLoad;
    return TenantLease(
      line: line,
      parties: detail.parties,
      lease: detail.lease,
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

  Future<WriteResult> addDocument(PickedAttachment file) {
    final problem = DocumentFileRules.problem(file.bytes);
    if (problem != null) return Future.value(WriteRefused(problem));
    return write('document|${file.name}|${file.bytes.length}', (_) async {
      await _documents.deposit(organization, partyId, file);
      await load();
    });
  }

  Future<WriteResult> replaceIdentity(PickedAttachment file) {
    final problem = DocumentFileRules.problem(file.bytes);
    if (problem != null) return Future.value(WriteRefused(problem));
    return write('identity|${file.name}|${file.bytes.length}', (_) async {
      await _documents.deposit(organization, partyId, file, identity: true);
      await load();
    });
  }

  Future<WriteResult> archiveDocument(LibraryDocument document) =>
      write('archive-document|${document.id}', (_) async {
        await _documents.archive(organization, document.id);
        await load();
      });

  String documentPath(LibraryDocument document) =>
      _documents.downloadPath(organization, document);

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
