import '../../../core/state/async_view_model.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';

/// Sécurité du compte pour la suppression (maquette 48) : dit si la double
/// authentification est active, donc quelle preuve fraîche l'écran demande.
class DeletionViewModel(final AccountService _service, {super.logger})
    extends AsyncViewModel<SecurityOverview> {
  @override
  Future<SecurityOverview> fetch() => _service.overview();
}
