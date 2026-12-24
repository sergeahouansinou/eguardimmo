import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'billing_app.dart';

ApiException _problem(String name, int status) =>
    apiProblem('subscription/$name', status: status);

class SubscriptionBackend({
  var String roles = 'subscription/roles_owner',
  var String subscription = 'subscription/subscription_active',
  var String plans = 'subscription/plans',
  var String usage = 'subscription/usage',
  var String invoices = 'subscription/invoices',
  var ApiException? subscriptionError,
  var ApiException? invoicesError,
  var String identity = 'organization/legal_identity',
  var ApiException? identityError,
  var ApiException? writeError,
  var bool requiresProof = true,
}) {
  var proven = false;

  Object? handle(RecordedCall call) {
    switch ((call.method, call.path)) {
      case ('GET', '$base/roles'):
        return apiFixture(roles);
      case ('GET', '$base/subscription'):
        return subscriptionError ?? apiFixture(subscription);
      case ('GET', '$base/subscription/plans'):
        return apiFixture(plans);
      case ('GET', '$base/subscription/usage'):
        return apiFixture(usage);
      case ('GET', '$base/legal-identity'):
        return identityError ?? apiFixture(identity);
      case ('GET', '$base/subscription/invoices'):
        return invoicesError ?? apiFixture(invoices);
      case ('POST', '/auth/reauthentication'):
        proven = true;
        return apiFixture('subscription/reauthentication');
      case ('POST', '$base/subscription/change'):
        return _write(apiFixture('subscription/subscription_active'));
      case ('POST', '$base/subscription/cancel'):
        return _write(apiFixture('subscription/subscription_cancelling'));
      case ('POST', '$base/subscription/resume'):
        return _write(apiFixture('subscription/subscription_active'));
      case ('POST', '$base/subscription/portal'):
        return _write(apiFixture('subscription/portal'));
      case ('POST', '$base/subscription/hosted-checkout'):
        return _write(apiFixture('subscription/hosted_checkout'));
    }
    return null;
  }

  Object? _write(Object? ok) {
    if (writeError != null) return writeError;
    if (requiresProof && !proven) {
      return _problem('problem_reauthentication_required', 403);
    }
    return ok;
  }
}

ApiException subscriptionProblem(String name, int status) =>
    _problem(name, status);
