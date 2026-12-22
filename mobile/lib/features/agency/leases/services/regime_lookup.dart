import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/lease_regime.dart';
import 'lease_errors.dart';
import 'leases_service.dart';

sealed class const RegimeLookup();

final class const RegimesFound(final List<Regime> regimes) extends RegimeLookup;

final class const RegimesUnsupported() extends RegimeLookup;

final class const RegimesFailed(final String message) extends RegimeLookup;

/// Les régimes proposés suivent le pays du lot : trois issues, jamais de panne
/// présentée comme « aucun régime ».
Future<RegimeLookup> lookupRegimes(
  LeasesService service,
  String organization,
  String unitId,
  AppLogger logger,
) async {
  try {
    return RegimesFound(await service.regimes(organization, unitId));
  } on ApiException catch (error) {
    return error.code == 'jurisdiction_unsupported'
        ? const RegimesUnsupported()
        : RegimesFailed(LeaseErrors.text(error));
  } on Exception catch (error, stack) {
    logger.error('Régimes illisibles', error: error, stack: stack);
    return const RegimesFailed(AsyncViewModel.genericFailure);
  }
}
