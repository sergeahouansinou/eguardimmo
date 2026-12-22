import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/billing_catalog.dart';
import '../models/billing_identity.dart';
import '../models/billing_invoice.dart';
import '../models/billing_subscription.dart';
import '../models/quota_usage.dart';

class const SubscriptionService(final ApiClient _api) {
  static const notFoundCode = 'subscription_not_found';
  static const identityNotFoundCode = 'legal_identity_not_found';

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/subscription';

  Future<BillingSubscription> subscription(String organization) async =>
      BillingSubscription.fromJson(
        Json.data(await _api.get(_base(organization)), 'abonnement'),
      );

  Future<PlansCatalog> plans(String organization) async =>
      PlansCatalog.fromJson(
        Json.object(await _api.get('${_base(organization)}/plans'), 'formules'),
      );

  Future<BillingIdentity> legalIdentity(String organization) async =>
      BillingIdentity.fromJson(
        Json.data(
          await _api.get(
            '/org/${PathIds.segment(organization)}/legal-identity',
          ),
          'identité légale',
        ),
      );

  Future<List<QuotaUsage>> usage(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/usage'),
      'utilisation',
    ))
      QuotaUsage.fromJson(Json.object(entry, 'quota')),
  ];

  Future<List<BillingInvoice>> invoices(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/invoices'),
      'factures',
    ))
      BillingInvoice.fromJson(Json.object(entry, 'facture')),
  ];

  Future<BillingSubscription> change(
    String organization, {
    required String plan,
    required BillingInterval interval,
  }) async => BillingSubscription.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/change',
        body: _choice(plan, interval),
      ),
      'abonnement',
    ),
  );

  Future<BillingSubscription> cancel(String organization) async =>
      BillingSubscription.fromJson(
        Json.data(
          await _api.post('${_base(organization)}/cancel'),
          'abonnement',
        ),
      );

  Future<BillingSubscription> resume(String organization) async =>
      BillingSubscription.fromJson(
        Json.data(
          await _api.post('${_base(organization)}/resume'),
          'abonnement',
        ),
      );

  Future<Uri> openPortal(String organization) async =>
      _link(await _api.post('${_base(organization)}/portal'), 'portail');

  Future<Uri> startHostedCheckout(
    String organization, {
    required String plan,
    required BillingInterval interval,
  }) async => _link(
    await _api.post(
      '${_base(organization)}/hosted-checkout',
      body: _choice(plan, interval),
    ),
    'paiement',
  );

  Map<String, Object?> _choice(String plan, BillingInterval interval) {
    if (!BillingPlan.isValidCode(plan)) {
      throw const FormatException('Formule invalide');
    }
    return {'plan': plan, 'interval': interval.wire};
  }

  Uri _link(Object? body, String where) {
    final url = Json.string(Json.data(body, where), 'url');
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw FormatException('$where : adresse https attendue');
    }
    return uri;
  }
}
