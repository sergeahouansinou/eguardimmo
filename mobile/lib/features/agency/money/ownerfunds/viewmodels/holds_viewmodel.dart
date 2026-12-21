import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/commands.dart';
import '../models/name_book.dart';
import '../models/payout_hold.dart';
import '../models/payouts_overview.dart';
import '../models/support.dart';
import '../services/holds_fees_service.dart';
import '../services/owner_funds_reporting_service.dart';

class const HoldsData(final List<PayoutHold> holds, final NameBook names) {}

class const HoldChoices(
  final List<MandantRef> mandants,
  final String currency,
) {}

class HoldsViewModel(
  final HoldsFeesService _service,
  final OwnerFundsReportingService _reporting,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<HoldsData> with IdempotentWrites<HoldsData> {
  bool _activeOnly = true;

  bool get activeOnly => _activeOnly;

  Future<void> showActiveOnly(bool value) {
    if (value == _activeOnly) return Future.value();
    _activeOnly = value;
    return load(keepPrevious: false);
  }

  @override
  Future<HoldsData> fetch() async {
    final holds = await _service.holds(organization, activeOnly: _activeOnly);
    final names = holds.isEmpty
        ? NameBook.empty
        : await _reporting.names(organization, [
            for (final hold in holds) hold.mandantId,
          ]);
    return HoldsData(holds, names);
  }

  /// Mandants proposés pour une nouvelle retenue : ceux du mois courant.
  Future<HoldChoices> mandantChoices() async {
    final overview = await _reporting.overview(organization, monthKey(clock()));
    return HoldChoices([
      for (final row in overview.rows) row.mandant,
    ], overview.toPay.currency);
  }

  Future<WriteResult> place(HoldCommand command) async {
    final result = await write(
      command.fingerprint,
      (key) => _service.place(organization, command, key: key),
    );
    if (result is WriteDone) await load();
    return result;
  }
}

/// Fiche d'une retenue ouverte depuis la liste : la levée renvoie la retenue
/// mise à jour par le serveur.
class HoldViewModel(
  final HoldsFeesService _service,
  final String organization,
  final PayoutHold _initial, {
  super.logger,
}) extends AsyncViewModel<PayoutHold> with IdempotentWrites<PayoutHold> {
  @override
  Future<PayoutHold> fetch() async => state.dataOrNull ?? _initial;

  Future<WriteResult> release(ReauthRunner reauth) async {
    final hold = state.dataOrNull ?? _initial;
    return write('release|${hold.id}', (key) async {
      late PayoutHold updated;
      await reauth(() async {
        updated = await _service.release(organization, hold.id, key: key);
      });
      replaceData(updated);
    });
  }
}
