import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/commands.dart';
import '../models/fee_simulation.dart';
import '../models/fee_statement.dart';
import '../models/name_book.dart';
import '../services/holds_fees_service.dart';
import '../services/owner_funds_reporting_service.dart';

class const FeesData(final List<FeeStatement> fees, final NameBook names) {}

class FeesViewModel(
  final HoldsFeesService _service,
  final OwnerFundsReportingService _reporting,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<FeesData> {
  String? _month;

  String? get month => _month;

  Future<void> selectMonth(String? month) {
    if (month == _month) return Future.value();
    _month = month;
    return load(keepPrevious: false);
  }

  @override
  Future<FeesData> fetch() async {
    final fees = await _service.fees(organization, month: _month);
    final names = fees.isEmpty
        ? NameBook.empty
        : await _reporting.names(organization, [
            for (final fee in fees) fee.mandantId,
          ]);
    return FeesData(fees, names);
  }
}

/// Simulation d'honoraires : lecture seule côté serveur (aucune écriture),
/// le résultat est celui du dernier calcul accepté.
class FeeSimulationViewModel(
  final HoldsFeesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<FeeMandate>>
    with IdempotentWrites<List<FeeMandate>> {
  FeeSimulation? _result;

  FeeSimulation? get result => _result;

  @override
  Future<List<FeeMandate>> fetch() => _service.activeMandates(organization);

  Future<WriteResult> simulate(FeeSimulationCommand command) {
    _result = null;
    return write(
      '${command.toBody()}',
      (_) async => _result = await _service.simulate(organization, command),
    );
  }
}
