import '../../../../core/state/async_view_model.dart';
import '../models/billing_invoice.dart';
import '../services/subscription_service.dart';

class InvoicesViewModel(
  final SubscriptionService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<BillingInvoice>> {
  @override
  Future<List<BillingInvoice>> fetch() => _service.invoices(organization);
}
