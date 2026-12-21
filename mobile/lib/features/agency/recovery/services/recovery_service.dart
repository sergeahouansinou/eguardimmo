import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/aged_balance.dart';
import '../models/debt_row.dart';
import '../models/debtor_account.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';

class const ReminderTarget({
  required final String leaseId,
  required final String partyId,
}) {}

class const ReceivableSelection({
  final List<String> installmentIds = const [],
  final List<String> invoiceIds = const [],
}) {
  bool get isEmpty => installmentIds.isEmpty && invoiceIds.isEmpty;

  Map<String, Object?> toJson() => {
    if (installmentIds.isNotEmpty) 'installment_ids': installmentIds,
    if (invoiceIds.isNotEmpty) 'invoice_ids': invoiceIds,
  };
}

/// Recouvrement d'une agence : dettes, dossiers, diligences, envois de pièces.
/// Chaque chemin vise `/org/{organisation}/recovery`.
class const RecoveryService(final ApiClient _api) {
  static const _debtPageSize = 100;
  static const _maxDebtPages = 10;

  Future<DebtBook> debts(String organization, DebtTab tab) async {
    final rows = <DebtRow>[];
    Map<String, Object?>? meta;
    for (var page = 1; page <= _maxDebtPages; page++) {
      final body = Json.object(
        await _api.get(
          '${_base(organization)}/debts',
          query: {'tab': tab.key, 'page': page, 'per_page': _debtPageSize},
        ),
        'dettes',
      );
      meta = Json.child(body, 'meta');
      rows.addAll([
        for (final entry in Json.dataList(body, 'dettes'))
          DebtRow.fromJson(Json.object(entry, 'dette')),
      ]);
      if (rows.length >= Json.integer(meta, 'total')) break;
      if (page == _maxDebtPages) throw const ListTruncatedException();
    }
    final tabs = Json.child(meta!, 'tabs');
    return DebtBook(
      rows: rows,
      summary: DebtSummary.fromJson(Json.child(meta, 'summary')),
      tabs: {
        for (final tab in DebtTab.values) tab: Json.integer(tabs, tab.key),
      },
    );
  }

  Future<DebtorAccount> debtorAccount(
    String organization,
    String party,
  ) async => DebtorAccount.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/debtors/${PathIds.uuid(party)}/account',
      ),
      'compte débiteur',
    ),
  );

  Future<Map<String, DebtRow>> debtorsByParty(String organization) async {
    final body = Json.object(
      await _api.get('${_base(organization)}/debtors'),
      'débiteurs',
    );
    return {
      for (final entry in Json.dataList(body, 'débiteurs'))
        Json.string(Json.child(Json.object(entry, 'débiteur'), 'party'), 'id'):
            _debtorRow(Json.object(entry, 'débiteur')),
    };
  }

  DebtRow _debtorRow(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    return DebtRow.fromJson({
      'party': party,
      'lease': {'id': '', 'reference': null},
      'outstanding': json['outstanding'],
      'items': json['items'],
      'oldest_due_date': json['oldest_due_date'],
      'days_overdue': json['days_overdue'],
      'has_account': true,
      'reminders': {'count': 0, 'last_on': null},
    });
  }

  Future<AgedBalance> agedBalance(String organization) async =>
      AgedBalance.fromJson(
        await _api.get('${_base(organization)}/aged-balance'),
      );

  Future<List<RecoveryCase>> cases(
    String organization, {
    CaseStatus? status,
    String? debtor,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_base(organization)}/cases',
        query: {
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
          'status': ?status?.key,
          'debtor': ?debtor,
        },
      ),
      'dossiers',
      RecoveryCase.fromJson,
    ),
  );

  Future<RecoveryCase> recoveryCase(String organization, String id) async =>
      RecoveryCase.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/cases/${PathIds.uuid(id)}'),
          'dossier',
        ),
      );

  Future<List<RecoveryAct>> acts(String organization, String id) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_base(organization)}/cases/${PathIds.uuid(id)}/acts',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'diligences',
          RecoveryAct.fromJson,
        ),
      );

  Future<Bundle> bundle(String organization, String id) async =>
      Bundle.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/bundles/${PathIds.uuid(id)}'),
          'envoi',
        ),
      );

  String bundleDownloadPath(String organization, String id) =>
      '${_base(organization)}/bundles/${PathIds.uuid(id)}/download';

  Future<RecoveryCase> openCase(
    String organization, {
    required String leaseId,
    required String partyId,
    required ReceivableSelection selection,
  }) async => RecoveryCase.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/cases',
        body: {
          'lease_id': PathIds.uuid(leaseId),
          'debtor_party_id': PathIds.uuid(partyId),
          ...selection.toJson(),
        },
      ),
      'dossier',
    ),
  );

  Future<void> addItems(
    String organization,
    String caseId,
    ReceivableSelection selection,
  ) async {
    await _api.post(
      '${_base(organization)}/cases/${PathIds.uuid(caseId)}/items',
      body: selection.toJson(),
    );
  }

  Future<void> removeItem(
    String organization,
    String caseId,
    String itemId,
  ) async {
    await _api.delete(
      '${_base(organization)}/cases/${PathIds.uuid(caseId)}/items/${PathIds.uuid(itemId)}',
    );
  }

  Future<RecoveryCase> changeStatus(
    String organization,
    String caseId,
    CaseStatus status, {
    String? reason,
  }) async => RecoveryCase.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/cases/${PathIds.uuid(caseId)}/status',
        body: {
          'status': status.key,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      ),
      'dossier',
    ),
  );

  Future<void> addAct(
    String organization,
    String caseId, {
    required ActType type,
    required String day,
    String note = '',
    String reference = '',
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_base(organization)}/cases/${PathIds.uuid(caseId)}/acts',
      body: {
        'type': type.key,
        'performed_on': day,
        if (note.isNotEmpty) 'note': note,
        if (reference.isNotEmpty) 'reference': reference,
      },
      headers: {'Idempotency-Key': idempotencyKey},
    );
  }

  Future<Bundle> generateBundle(String organization, String caseId) async =>
      Bundle.fromJson(
        Json.data(
          await _api.post(
            '${_base(organization)}/cases/${PathIds.uuid(caseId)}/bundles',
          ),
          'envoi',
        ),
      );

  Future<void> transmit(
    String organization,
    String bundleId, {
    required String recipientPartyId,
    int? validDays,
  }) async {
    await _api.post(
      '${_base(organization)}/bundles/${PathIds.uuid(bundleId)}/transmissions',
      body: {
        'recipient_party_id': PathIds.uuid(recipientPartyId),
        'valid_days': ?validDays,
      },
    );
  }

  Future<void> revokeTransmission(String organization, String id) async {
    await _api.post(
      '${_base(organization)}/transmissions/${PathIds.uuid(id)}/revoke',
    );
  }

  Future<void> resendTransmission(String organization, String id) async {
    await _api.post(
      '${_base(organization)}/transmissions/${PathIds.uuid(id)}/resend',
    );
  }

  Future<List<ReminderResult>> sendReminders(
    String organization,
    List<ReminderTarget> targets, {
    required String idempotencyKey,
  }) async {
    final body = Json.object(
      await _api.post(
        '${_base(organization)}/reminders',
        body: {
          'targets': [
            for (final target in targets)
              {
                'lease_id': PathIds.uuid(target.leaseId),
                'party_id': PathIds.uuid(target.partyId),
              },
          ],
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      'relances',
    );
    return [
      for (final entry in Json.dataList(body, 'relances'))
        ReminderResult.fromJson(Json.object(entry, 'relance')),
    ];
  }

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/recovery';
}
