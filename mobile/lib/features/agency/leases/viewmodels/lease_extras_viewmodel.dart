import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../money/rent/models/lease_balance.dart';
import '../models/lease_tenancy.dart';
import '../services/lease_extras_service.dart';

class LeaseExtrasViewModel(
  final LeaseExtrasService _service,
  final String organization,
  final String leaseId, {
  super.logger,
}) extends AsyncViewModel<LeaseExtras> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  Future<(T?, bool)> _read<T>(Future<T> Function() read) async {
    try {
      return (await read(), false);
    } on ApiException catch (error) {
      if (error.cancelled) rethrow;
      logger.warning('Lecture complémentaire du bail impossible', error: error);
      return (null, true);
    }
  }

  @override
  Future<LeaseExtras> fetch() async {
    final (tenancy, balance) = await (
      _read<LeaseTenancy>(() => _service.tenancy(organization, leaseId)),
      _read<LeaseBalance>(() => _service.balance(organization, leaseId)),
    ).wait;
    return LeaseExtras(
      tenancy: tenancy.$1,
      tenancyUnavailable: tenancy.$2,
      balance: balance.$1,
      balanceUnavailable: balance.$2,
    );
  }
}
