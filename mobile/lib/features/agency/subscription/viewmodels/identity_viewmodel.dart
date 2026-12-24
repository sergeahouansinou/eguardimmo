import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/billing_identity.dart';
import '../services/subscription_service.dart';

/// `null` = aucune identité légale enregistrée ; une panne reste une panne.
class IdentityViewModel(
  final SubscriptionService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<BillingIdentity?> {
  @override
  Future<BillingIdentity?> fetch() async {
    try {
      return await _service.legalIdentity(organization);
    } on ApiException catch (error) {
      if (error.isNotFound &&
          error.code == SubscriptionService.identityNotFoundCode) {
        return null;
      }
      rethrow;
    }
  }
}
