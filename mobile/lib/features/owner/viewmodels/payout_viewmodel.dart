import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/payout_entry.dart';
import '../services/owner_finance_service.dart';

/// Le serveur n'expose pas de fiche par virement : la fiche se lit dans la
/// liste des virements de l'agence.
class PayoutViewModel(
  final OwnerFinanceService _service,
  final String agencyId,
  final String id, {
  super.logger,
}) extends AsyncViewModel<PayoutEntry> {
  @override
  Future<PayoutEntry> fetch() async {
    for (final entry in await _service.payouts(agencyId)) {
      if (entry.id == id) return entry;
    }
    throw const ApiException(
      statusCode: 404,
      message: 'Ce virement est introuvable.',
    );
  }
}
