import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../models/agency_access.dart';
import '../../services/agency_access_service.dart';
import '../models/billing_catalog.dart';
import '../models/billing_subscription.dart';
import '../models/quota_usage.dart';
import '../models/subscription_overview.dart';
import '../services/subscription_service.dart';

/// Les écritures laissent remonter l'ApiException : l'écran les range avec
/// `guardedWrite` (2FA et preuve d'identité comprises).
class SubscriptionViewModel(
  final SubscriptionService _service,
  final AgencyAccessService _access,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<SubscriptionOverview> {
  static const _managers = {'owner', 'admin'};

  bool _busy = false;
  bool _awaitingPayment = false;

  bool get busy => _busy;
  bool get awaitingPayment => _awaitingPayment;

  @override
  Future<SubscriptionOverview> fetch() async {
    final first = await Future.wait<Object?>([
      _access.access(organization),
      _subscriptionOrNull(),
    ]);
    final canManage = _managers.contains((first[0]! as AgencyAccess).role);
    final subscription = first[1] as BillingSubscription?;
    if (subscription == null) {
      return SubscriptionOverview(
        subscription: null,
        catalog: null,
        usage: const [],
        canManage: canManage,
      );
    }
    final rest = await Future.wait<Object?>([
      _service.plans(organization),
      _service.usage(organization),
    ]);
    if (subscription.paid) _awaitingPayment = false;
    return SubscriptionOverview(
      subscription: subscription,
      catalog: rest[0]! as PlansCatalog,
      usage: rest[1]! as List<QuotaUsage>,
      canManage: canManage,
    );
  }

  Future<BillingSubscription?> _subscriptionOrNull() async {
    try {
      return await _service.subscription(organization);
    } on ApiException catch (error) {
      if (error.isNotFound && error.code == SubscriptionService.notFoundCode) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> change(String plan, BillingInterval interval) => _write(
    () => _service.change(organization, plan: plan, interval: interval),
  );

  Future<void> cancel() => _write(() => _service.cancel(organization));

  Future<void> resume() => _write(() => _service.resume(organization));

  Future<Uri> openPortal() => _guarded(() => _service.openPortal(organization));

  Future<Uri> startHostedCheckout(String plan, BillingInterval interval) =>
      _guarded(
        () => _service.startHostedCheckout(
          organization,
          plan: plan,
          interval: interval,
        ),
      );

  void markAwaitingPayment() {
    _awaitingPayment = true;
    notifySafely();
  }

  Future<void> refreshAfterReturn() async {
    if (_awaitingPayment) await load();
  }

  Future<void> _write(Future<BillingSubscription> Function() action) async {
    await _guarded(action);
    await load();
  }

  Future<T> _guarded<T>(Future<T> Function() action) async {
    _busy = true;
    notifySafely();
    try {
      return await action();
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
