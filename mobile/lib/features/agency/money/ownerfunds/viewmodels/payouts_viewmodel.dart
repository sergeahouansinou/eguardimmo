import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/name_book.dart';
import '../models/payout_batch.dart';
import '../models/payout_evaluation.dart';
import '../models/payouts_overview.dart';
import '../models/support.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/payout_service.dart';

class const PayoutsData({
  required final PayoutPreview preview,
  required final Tolerant<PayoutsOverview> overview,
  required final NameBook names,
}) {}

/// Onglet « À reverser » : aperçu du serveur, noms et KPI du mois, sélection
/// des mandants puis préparation du lot.
class PayoutsViewModel(
  final PayoutService _payouts,
  final OwnerFundsReportingService _reporting,
  final String organization, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<PayoutsData> with IdempotentWrites<PayoutsData> {
  Set<String>? _chosen;
  PayoutBatch? _created;

  PayoutBatch? get created => _created;

  String get month => monthKey(clock());

  Set<String> get selected {
    final data = state.dataOrNull;
    if (data == null) return const {};
    return _chosen ??= {
      for (final account in data.preview.accounts)
        if (account.isReversible) account.mandantId,
    };
  }

  List<PayoutEvaluation> get picked {
    final data = state.dataOrNull;
    if (data == null) return const [];
    final ids = selected;
    return [
      for (final account in data.preview.accounts)
        if (ids.contains(account.mandantId)) account,
    ];
  }

  @override
  Future<PayoutsData> fetch() async {
    final overviewFuture = Tolerant.capture(
      () => _reporting.overview(organization, month),
    );
    final preview = await _payouts.preview(organization);
    final overview = await overviewFuture;
    final known = overview.value?.names ?? const <String, String>{};
    final unknown = [
      for (final account in preview.accounts)
        if (!known.containsKey(account.mandantId)) account.mandantId,
    ];
    final fetched = unknown.isEmpty
        ? NameBook.empty
        : await _reporting.names(organization, unknown);
    return PayoutsData(
      preview: preview,
      overview: overview,
      names: NameBook(known).merged(fetched),
    );
  }

  @override
  void resetForKeyChange() {
    _chosen = null;
    _created = null;
  }

  void toggle(String mandantId) {
    final next = {...selected};
    if (!next.remove(mandantId)) next.add(mandantId);
    _chosen = next;
    notifySafely();
  }

  void selectAll(bool value) {
    final data = state.dataOrNull;
    if (data == null) return;
    _chosen = value
        ? {
            for (final account in data.preview.accounts)
              if (account.isReversible) account.mandantId,
          }
        : <String>{};
    notifySafely();
  }

  Future<WriteResult> createBatch() {
    final ids = [for (final account in picked) account.mandantId];
    if (ids.isEmpty) return Future.value(const WriteIgnored());
    _created = null;
    return write(
      'batch|${(List.of(ids)..sort()).join(',')}',
      (key) async =>
          _created = await _payouts.create(organization, ids, key: key),
    );
  }
}
