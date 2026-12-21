import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/closing.dart';
import '../models/commands.dart';
import '../models/support.dart';
import '../models/trust.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/trust_service.dart';

class const TrustData(
  final TrustCoverage coverage,
  final List<TrustDeposit> deposits,
) {}

/// Fonds de tiers : couverture, apports sur fonds propres et prélèvements
/// d'honoraires. Chaque écriture exige la preuve d'identité.
class TrustViewModel(
  final TrustService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<TrustData> with IdempotentWrites<TrustData> {
  @override
  Future<TrustData> fetch() async => TrustData(
    await _service.coverage(organization),
    await _service.deposits(organization),
  );

  Future<WriteResult> requestDeposit(
    TrustMovementCommand command,
    ReauthRunner reauth,
  ) => _reload(
    write(
      'deposit|${command.fingerprint}',
      (key) => reauth(
        () => _service.requestDeposit(organization, command, key: key),
      ),
    ),
  );

  Future<WriteResult> confirmDeposit(
    TrustDeposit deposit,
    ReauthRunner reauth,
  ) => _reload(
    write(
      'confirm|${deposit.id}',
      (key) => reauth(
        () => _service.confirmDeposit(organization, deposit.id, key: key),
      ),
    ),
  );

  Future<WriteResult> withdrawFees(
    TrustMovementCommand command,
    ReauthRunner reauth,
  ) => _reload(
    write(
      'withdraw|${command.fingerprint}',
      (key) =>
          reauth(() => _service.withdrawFees(organization, command, key: key)),
    ),
  );

  Future<WriteResult> _reload(Future<WriteResult> pending) async {
    final result = await pending;
    if (result is WriteDone) await load();
    return result;
  }
}

class const ClosingData({
  required final List<ClosedPeriod> periods,
  required final ClosingChecklist checklist,
}) {
  bool isClosed(String month) => periods.any((period) => period.month == month);
}

/// Clôture mensuelle : étapes du mois choisi, périodes déjà closes et
/// verrouillage du mois par le serveur.
class ClosingViewModel(
  final TrustService _service,
  final OwnerFundsReportingService _reporting,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<ClosingData> with IdempotentWrites<ClosingData> {
  late String _month = recentMonths(clock(), 2).last;
  List<String> _warnings = const [];

  String get month => _month;

  List<String> get months => recentMonths(clock(), 12);

  List<String> get warnings => _warnings;

  Future<void> selectMonth(String month) {
    if (month == _month) return Future.value();
    _month = month;
    _warnings = const [];
    return load(keepPrevious: false);
  }

  @override
  Future<ClosingData> fetch() async => ClosingData(
    periods: await _service.periods(organization),
    checklist: await _reporting.closing(organization, _month),
  );

  Future<WriteResult> close(ReauthRunner reauth) async {
    final month = _month;
    final result = await write('close|$month', (key) async {
      late CloseResult closed;
      await reauth(() async {
        closed = await _service.closeMonth(organization, month, key: key);
      });
      _warnings = closed.warnings;
    });
    if (result is WriteDone) await load();
    return result;
  }
}
