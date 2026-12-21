import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../models/online_payment.dart';
import '../models/payment_account.dart';

class const OnlinePaymentsService(final ApiClient _api) {
  static const pageSize = 100;
  static const maxPages = 10;

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  Future<OnlinePaymentsPage> page(
    String organization, {
    required OnlineTab tab,
    required int page,
    String query = '',
  }) async => OnlinePaymentsPage.fromJson(
    await _api.get(
      '${_org(organization)}/online-payments/overview',
      query: {
        'tab': tab.key,
        'page': page,
        'per_page': pageSize,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    ),
  );

  Future<PaymentAccountState> account(String organization) async =>
      PaymentAccountState.fromBody(
        await _api.get('${_org(organization)}/payments/account'),
      );

  Future<PaymentAccount> onboard(String organization) async =>
      PaymentAccount.fromJson(
        Json.data(
          await _api.post('${_org(organization)}/payments/account'),
          'compte de paiement',
        ),
      );
}
