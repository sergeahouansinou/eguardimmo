import '../../../../../core/services/api_client.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/commands.dart';
import '../models/name_book.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_request.dart';
import '../models/support.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/payout_request_service.dart';

class const RequestsData(
  final List<PayoutAccountRequest> requests,
  final NameBook names,
) {}

class PayoutRequestsViewModel(
  final PayoutRequestService _service,
  final OwnerFundsReportingService _reporting,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RequestsData> {
  RequestStatus _status = RequestStatus.pending;

  RequestStatus get status => _status;

  Future<void> selectStatus(RequestStatus status) {
    if (status == _status) return Future.value();
    _status = status;
    return load(keepPrevious: false);
  }

  @override
  Future<RequestsData> fetch() async {
    final requests = await _service.list(organization, _status);
    final names = requests.isEmpty
        ? NameBook.empty
        : await _reporting.names(organization, [
            for (final request in requests) request.mandantId,
          ]);
    return RequestsData(requests, names);
  }
}

/// Fiche d'une demande : décision (approbation avec ressaisie de l'IBAN, ou
/// refus motivé) et pièce justificative. Le serveur refuse une demande
/// modifiée entre-temps (`lock_version`).
class PayoutRequestViewModel(
  final PayoutRequestService _service,
  final String organization,
  final PayoutAccountRequest _initial, {
  super.logger,
}) extends AsyncViewModel<PayoutAccountRequest>
    with IdempotentWrites<PayoutAccountRequest> {
  @override
  Future<PayoutAccountRequest> fetch() async => state.dataOrNull ?? _initial;

  PayoutAccountRequest get current => state.dataOrNull ?? _initial;

  Future<WriteResult> approve(ApproveCommand command, ReauthRunner reauth) {
    final request = current;
    return write('approve|${request.id}|${command.fingerprint}', (_) async {
      late PayoutAccountRequest updated;
      await reauth(() async {
        updated = await _service.approve(organization, request, command);
      });
      replaceData(updated);
    });
  }

  Future<WriteResult> reject(String reason, ReauthRunner reauth) {
    final request = current;
    return write('reject|${request.id}|$reason', (_) async {
      late PayoutAccountRequest updated;
      await reauth(() async {
        updated = await _service.reject(organization, request, reason);
      });
      replaceData(updated);
    });
  }

  Future<DownloadedFile> proof() => _service.proof(organization, current.id);
}
