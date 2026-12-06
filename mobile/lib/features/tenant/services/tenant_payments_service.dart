import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/online_payment.dart';

class const TenantPaymentsService(final ApiClient _api) {
  Future<PaymentOptions> options(String leaseId) async =>
      PaymentOptions.fromJson(
        Json.data(
          await _api.get(
            '/tenant/online-payments/options',
            query: {'lease': PathIds.uuid(leaseId)},
          ),
          'options de paiement',
        ),
      );

  /// [clientId] identifie la demande : rejouée à l'identique après une
  /// coupure, elle renvoie le même paiement au lieu d'en créer un second.
  Future<OnlinePayment> create({
    required String leaseId,
    required List<String> installmentIds,
    required OnlineMethod method,
    required String clientId,
  }) async => OnlinePayment.fromJson(
    Json.data(
      await _api.post(
        '/tenant/online-payments',
        body: {
          'lease': PathIds.uuid(leaseId),
          'installments': [for (final id in installmentIds) PathIds.uuid(id)],
          'method': method.wire,
          'client_id': clientId,
        },
      ),
      'paiement en ligne',
    ),
  );

  Future<OnlinePayment> payment(String id) async => OnlinePayment.fromJson(
    Json.data(
      await _api.get('/tenant/online-payments/${PathIds.uuid(id)}'),
      'paiement en ligne',
    ),
  );

  Future<OnlinePayment> cancel(String id) async => OnlinePayment.fromJson(
    Json.data(
      await _api.post('/tenant/online-payments/${PathIds.uuid(id)}/cancel'),
      'paiement en ligne',
    ),
  );
}
