import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_detail.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../../services/agency_maintenance_service.dart';

class RequestDetailData({
  required final InterventionDetail detail,
  required final String? natureLabel,
}) {}

class RequestDetailViewModel(
  final AgencyMaintenanceService _service,
  final MaintenanceCatalogService _catalog,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<RequestDetailData>
    with IdempotentWrites<RequestDetailData> {
  @override
  Future<RequestDetailData> fetch() async {
    final (detail, natures) = await (
      _service.intervention(organization, id),
      _catalog.natures(organization),
    ).read;
    final nature = detail.summary.natureTermId;
    return RequestDetailData(
      detail: detail,
      natureLabel: natures
          .where((term) => term.id == nature)
          .map((term) => term.label)
          .firstOrNull,
    );
  }

  Future<WriteResult> qualify(QualifyCommand command) => _change(
    'qualify|${command.priority.name}|${command.responsibility.key}|${command.dueOn}',
    (detail, key) => _service.qualify(
      organization,
      id,
      command,
      lockVersion: detail.lockVersion,
      estimatedAmount: null,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> decline(DeclineCommand command) => _change(
    'decline|${command.reason.key}|${command.note}',
    (detail, key) => _service.decline(
      organization,
      id,
      command,
      lockVersion: detail.lockVersion,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> cancel() => _change(
    'cancel',
    (detail, key) => _service.cancel(
      organization,
      id,
      lockVersion: detail.lockVersion,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> comment(CommentCommand command) => _change(
    'comment|${command.visibleToTenant}|${command.text}',
    (detail, key) =>
        _service.comment(organization, id, command, idempotencyKey: key),
  );

  Future<WriteResult> _change(
    String fingerprint,
    Future<void> Function(InterventionDetail detail, String key) send,
  ) async {
    final detail = state.dataOrNull?.detail;
    if (detail == null) return const WriteIgnored();
    final result = await write(
      '$fingerprint|${detail.lockVersion}',
      (key) => send(detail, key),
    );
    final stale = result is WriteRefused && result.status == 409;
    if (result is WriteDone || stale) await load();
    return result;
  }
}
