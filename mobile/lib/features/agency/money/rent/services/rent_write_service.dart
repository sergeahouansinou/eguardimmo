import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/installment.dart';
import '../models/payment_commands.dart';
import '../models/rent_batches.dart';
import '../models/rent_payment.dart';
import '../models/rent_receipt.dart';

class const RentWriteService(final ApiClient _api) {
  static const batchLimit = 50;

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/rent';

  Map<String, String> _key(String key) => {'Idempotency-Key': key};

  Future<RentPayment> recordPayment(
    String organization,
    NewPayment payment, {
    required String idempotencyKey,
  }) async => RentPayment.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/payments',
        body: payment.body(idempotencyKey),
        headers: _key(idempotencyKey),
      ),
      'paiement',
    ),
  );

  Future<RentPayment> cancelPayment(
    String organization,
    String paymentId,
    String reason, {
    required String idempotencyKey,
  }) async => RentPayment.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/payments/${PathIds.uuid(paymentId)}/cancel',
        body: {'reason': reason},
        headers: _key(idempotencyKey),
      ),
      'paiement',
    ),
  );

  Future<Installment> issueNotice(
    String organization,
    String installmentId, {
    required String idempotencyKey,
  }) async => _installment(
    await _api.post(
      '${_base(organization)}/installments/${PathIds.uuid(installmentId)}/issue',
      headers: _key(idempotencyKey),
    ),
  );

  Future<Installment> cancelInstallment(
    String organization,
    String installmentId,
    String reason, {
    required String idempotencyKey,
  }) async => _installment(
    await _api.post(
      '${_base(organization)}/installments/${PathIds.uuid(installmentId)}/cancel',
      body: {'reason': reason},
      headers: _key(idempotencyKey),
    ),
  );

  Future<RentReceipt> issueReceipt(
    String organization,
    String installmentId, {
    required String idempotencyKey,
  }) async => RentReceipt.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/installments/${PathIds.uuid(installmentId)}/receipt',
        headers: _key(idempotencyKey),
      ),
      'quittance',
    ),
  );

  Future<BatchReport> issueDueNotices(
    String organization, {
    required String idempotencyKey,
  }) async => BatchReport.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/installments/issue-due',
        body: {'limit': batchLimit},
        headers: _key(idempotencyKey),
      ),
      'avis échus',
    ),
  );

  Future<BatchReport> issuePendingReceipts(
    String organization, {
    required String idempotencyKey,
  }) async => BatchReport.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/receipts/issue-pending',
        body: {'limit': batchLimit},
        headers: _key(idempotencyKey),
      ),
      'quittances en attente',
    ),
  );

  Future<GenerationReport> generateInstallments(
    String organization,
    String leaseId, {
    required String idempotencyKey,
  }) async => GenerationReport.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/leases/${PathIds.uuid(leaseId)}/installments/generate',
        headers: _key(idempotencyKey),
      ),
      'génération',
    ),
  );

  Future<RefundResult> refundAdvance(
    String organization,
    RefundCommand command, {
    required String idempotencyKey,
  }) async {
    final data = Json.data(
      await _api.post(
        '${_base(organization)}/leases/${PathIds.uuid(command.leaseId)}/refunds',
        body: command.body,
        headers: _key(idempotencyKey),
      ),
      'remboursement',
    );
    return RefundResult(
      id: Json.string(data, 'id'),
      slices: Json.integer(data, 'slices'),
      replayed: Json.boolean(data, 'replayed'),
    );
  }

  Installment _installment(Object? body) =>
      Installment.fromJson(Json.data(body, 'échéance'));
}
