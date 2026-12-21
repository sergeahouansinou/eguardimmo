import 'dart:typed_data';

import '../../../../../core/state/idempotent_writes.dart';
import '../models/bank_account.dart';
import '../models/bank_reconciliation.dart';
import '../services/banking_service.dart';
import '../services/reconciliation_service.dart';
import 'banking_viewmodel.dart';

class ReconciliationsViewModel(
  final ReconciliationService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<List<BankReconciliation>> {
  @override
  Future<List<BankReconciliation>> fetch() =>
      _service.reconciliations(organization);
}

class ReconciliationViewModel(
  final ReconciliationService _service,
  final String organization,
  final String reconciliationId, {
  super.logger,
}) extends BankingViewModel<BankReconciliation>
    with IdempotentWrites<BankReconciliation> {
  @override
  Future<BankReconciliation> fetch() =>
      _service.reconciliation(organization, reconciliationId);

  String get proofPath => _service.proofPath(organization, reconciliationId);

  Future<WriteResult> validate() async {
    final result = await write('validate|$reconciliationId', (key) async {
      await _service.validateReconciliation(
        organization,
        reconciliationId,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}

class ReconciliationBuildViewModel(
  final BankingService _banking,
  final ReconciliationService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<List<BankAccount>>
    with IdempotentWrites<List<BankAccount>> {
  String? builtId;

  @override
  Future<List<BankAccount>> fetch() async => [
    for (final account in await _banking.accounts(organization))
      if (!account.closed) account,
  ];

  Future<WriteResult> build({
    required String accountId,
    required String month,
    int? bankBalance,
    ({Uint8List bytes, String name})? proof,
  }) => write('build|$accountId|$month|$bankBalance|'
      '${proof == null ? 0 : Object.hashAll(proof.bytes)}', (key) async {
    final built = await _service.buildReconciliation(
      organization,
      accountId: accountId,
      month: month,
      bankBalance: bankBalance,
      proof: proof,
      idempotencyKey: key,
    );
    builtId = built.id;
  });
}
