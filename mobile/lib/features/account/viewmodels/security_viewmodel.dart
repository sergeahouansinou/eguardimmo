import '../../../core/state/async_view_model.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';

class SecurityViewModel(final AccountService _service, {super.logger})
    extends AsyncViewModel<SecuritySnapshot> {
  @override
  Future<SecuritySnapshot> fetch() => _service.security();
}
