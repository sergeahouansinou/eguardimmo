import '../../org_ui/ag_badge.dart';
import '../models/billing_invoice.dart';
import '../models/billing_subscription.dart';

extension SubscriptionStatusTone on SubscriptionStatus {
  AgTone get agTone => switch (this) {
    SubscriptionStatus.trialing || SubscriptionStatus.cancelling => AgTone.warn,
    SubscriptionStatus.active => AgTone.ok,
    SubscriptionStatus.pastDue => AgTone.error,
    SubscriptionStatus.free || SubscriptionStatus.ended => AgTone.neutral,
  };
}

extension InvoiceStatusTone on BillingInvoice {
  AgTone get agTone => switch (status) {
    'paid' => AgTone.ok,
    'open' => AgTone.warn,
    'uncollectible' => AgTone.error,
    _ => AgTone.neutral,
  };
}
