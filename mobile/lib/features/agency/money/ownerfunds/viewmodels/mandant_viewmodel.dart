import '../../../../../core/services/api_client.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/commands.dart';
import '../models/mandant_payout_detail.dart';
import '../models/payout_evaluation.dart';
import '../models/payout_hold.dart';
import '../models/support.dart';
import '../services/holds_fees_service.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/payout_service.dart';

class const MandantData({
  required final PayoutEvaluation evaluation,
  required final Tolerant<MandantPayoutDetail> detail,
  required final List<PayoutHold> holds,
  required final String month,
}) {
  String? get name => detail.value?.mandant.name;
}

/// Compte d'un mandant : ce qui est reversible, le calcul du mois, les
/// retenues actives et le compte rendu de gestion.
class MandantViewModel(
  final PayoutService _payouts,
  final OwnerFundsReportingService _reporting,
  final HoldsFeesService _holds,
  final String organization,
  final String mandantId, {
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<MandantData> with IdempotentWrites<MandantData> {
  @override
  Future<MandantData> fetch() async {
    final month = monthKey(clock());
    final detail = Tolerant.capture(
      () => _reporting.mandantDetail(organization, mandantId, month),
    );
    final evaluation = await _payouts.account(organization, mandantId);
    final holds = await _holds.holdsOf(organization, mandantId);
    return MandantData(
      evaluation: evaluation,
      detail: await detail,
      holds: holds,
      month: month,
    );
  }

  Future<WriteResult> placeHold(HoldCommand command) async {
    final result = await write(
      command.fingerprint,
      (key) => _holds.place(organization, command, key: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> releaseHold(PayoutHold hold, ReauthRunner reauth) async {
    final result = await write(
      'release|${hold.id}',
      (key) => reauth(() => _holds.release(organization, hold.id, key: key)),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<DownloadedFile> report(String reportId) =>
      _reporting.managementReport(organization, reportId);
}
