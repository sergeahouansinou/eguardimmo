import 'billing_catalog.dart';
import 'billing_subscription.dart';
import 'quota_usage.dart';

class const SubscriptionOverview({
  required final BillingSubscription? subscription,
  required final PlansCatalog? catalog,
  required final List<QuotaUsage> usage,
  required final bool canManage,
}) {
  bool get absent => subscription == null;
}
