import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_documents.dart';
import '../models/mandate_end_request.dart';
import '../models/mandate_overview.dart';
import '../services/mandates_reporting_service.dart';
import '../services/mandates_service.dart';

class MandateViewModel(
  final MandatesService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<MandateDetail> with IdempotentWrites<MandateDetail> {
  @override
  Future<MandateDetail> fetch() => _service.detail(organization, id);

  Future<WriteResult> activate(ActivateCommand command) => _act(
    'activate|${command.signedOn}|${command.signedFileId}',
    (detail) => _service.activate(
      organization,
      id,
      command,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> suspend() => _act(
    'suspend',
    (detail) => _service.suspend(organization, id, detail.lockVersion),
  );

  Future<WriteResult> resume() => _act(
    'resume',
    (detail) => _service.resume(organization, id, detail.lockVersion),
  );

  Future<WriteResult> terminate(TerminateCommand command) => _act(
    'terminate|${command.noticeGivenOn}|${command.effectiveOn}|${command.reason}',
    (detail) => _service.terminate(
      organization,
      id,
      command,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> renew(int months) => _act(
    'renew|$months',
    (detail) => _service.renew(
      organization,
      id,
      months,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> amend(AmendCommand command) => _act(
    'amend|${command.toJson(0)}',
    (detail) => _service.amendTerms(
      organization,
      id,
      command,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> archive() =>
      _act('archive', (_) => _service.archive(organization, id));

  Future<WriteResult> restore() =>
      _act('restore', (_) => _service.restore(organization, id));

  Future<WriteResult> addUnit(UnitInput unit) => _act(
    'add-unit|${unit.toJson()}',
    (detail) => _service.addUnit(
      organization,
      id,
      unit,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> removeUnit(String lineId) => _act(
    'remove-unit|$lineId',
    (detail) => _service.removeUnit(
      organization,
      id,
      lineId,
      lockVersion: detail.lockVersion,
    ),
  );

  Future<WriteResult> endUnit(String lineId, DateTime endDate) => _act(
    'end-unit|$lineId|$endDate',
    (detail) => _service.endUnit(
      organization,
      id,
      lineId,
      endDate,
      lockVersion: detail.lockVersion,
    ),
  );

  /// La `lock_version` fait partie de la demande : une fiche relue change la
  /// clé. Après un succès, ou un 409 (fiche modifiée entre-temps), la fiche
  /// est relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(MandateDetail detail) send,
  ) async {
    final detail = state.dataOrNull;
    if (detail == null) return const WriteIgnored();
    final result = await write(
      '$fingerprint|${detail.lockVersion}',
      (_) => send(detail),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}

class MandateEndRequestViewModel(
  final MandatesService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<MandateEndRequest?>
    with IdempotentWrites<MandateEndRequest?> {
  @override
  Future<MandateEndRequest?> fetch() => _service.endRequest(organization, id);

  Future<WriteResult> dismiss(String? note) async {
    final result = await write(
      'dismiss|$note',
      (_) => _service.dismissEndRequest(organization, id, note),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}

class MandateOverviewViewModel(
  final MandatesReportingService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<MandateOverview> {
  @override
  Future<MandateOverview> fetch() => _service.mandateOverview(organization, id);
}

class MandateDocumentsViewModel(
  final MandatesService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<List<MandateDocument>>
    with IdempotentWrites<List<MandateDocument>> {
  @override
  Future<List<MandateDocument>> fetch() => _service.documents(organization, id);

  Future<WriteResult> share(ShareCommand command) => _reload(
    'share|${command.storedFileId}|${command.kind.key}',
    (_) => _service.share(organization, id, command),
  );

  Future<WriteResult> unshare(String documentId) => _reload(
    'unshare|$documentId',
    (_) => _service.unshare(organization, id, documentId),
  );

  Future<WriteResult> _reload(
    String fingerprint,
    Future<void> Function(String key) send,
  ) async {
    final result = await write(fingerprint, send);
    if (result is WriteDone || result is WriteRefused) await load();
    return result;
  }
}
