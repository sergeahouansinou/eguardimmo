import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/utils/cursor_pages.dart';
import '../../viewmodels/banking_viewmodel.dart';
import '../models/online_payment.dart';
import '../models/payment_account.dart';
import '../services/online_payments_service.dart';

class const OnlinePaymentsData({
  required final List<OnlinePayment> items,
  required final OnlineKpis kpis,
  required final Map<String, int> tabs,
}) {}

class OnlinePaymentsViewModel(
  final OnlinePaymentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<OnlinePaymentsData> {
  OnlineTab _tab = OnlineTab.all;
  String _query = '';

  OnlineTab get tab => _tab;
  String get query => _query;

  Future<void> selectTab(OnlineTab tab) {
    if (tab == _tab) return Future.value();
    _tab = tab;
    return load(keepPrevious: false);
  }

  Future<void> search(String query) {
    if (query.trim() == _query) return Future.value();
    _query = query.trim();
    return load(keepPrevious: false);
  }

  @override
  Future<OnlinePaymentsData> fetch() async {
    final first = await _service.page(
      organization,
      tab: _tab,
      page: 1,
      query: _query,
    );
    if (first.lastPage > OnlinePaymentsService.maxPages) {
      throw const ListTruncatedException();
    }
    final items = [...first.items];
    for (var page = 2; page <= first.lastPage; page++) {
      items.addAll(
        (await _service.page(
          organization,
          tab: _tab,
          page: page,
          query: _query,
        )).items,
      );
    }
    return OnlinePaymentsData(items: items, kpis: first.kpis, tabs: first.tabs);
  }
}

class PaymentAccountViewModel(
  final OnlinePaymentsService _service,
  final String organization, {
  super.logger,
}) extends BankingViewModel<PaymentAccountState>
    with IdempotentWrites<PaymentAccountState> {
  Uri? _pendingUrl;

  Uri? get pendingUrl => _pendingUrl;

  @override
  Future<PaymentAccountState> fetch() => _service.account(organization);

  /// Ouvre ou reprend l'ouverture du compte chez le prestataire ; l'adresse
  /// hébergée n'est conservée que le temps de l'ouvrir.
  Future<WriteResult> onboard(ReauthRunner reauth) async {
    PaymentAccount? answer;
    final result = await write('onboard|$organization', (_) async {
      await reauth(() async {
        answer = await _service.onboard(organization);
      });
    });
    final url = answer?.onboardingUrl;
    _pendingUrl = url == null ? null : Uri.tryParse(url);
    if (result is WriteDone) await load();
    return result;
  }
}
