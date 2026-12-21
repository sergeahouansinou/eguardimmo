import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/report_commands.dart';
import '../models/report_detail.dart';
import '../services/reports_service.dart';

class ReportViewModel(
  final ReportsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<ReportDetail> with IdempotentWrites<ReportDetail> {
  String? _rectificationId;

  String? get rectificationId => _rectificationId;

  @override
  Future<ReportDetail> fetch() => _service.report(organization, id);

  Future<WriteResult> update(UpdateReportCommand command) => _act(
    'update|${command.sections.map((s) => s.key)}|${command.options.toJson()}|${command.notify}',
    (detail, _) => _service.update(
      organization,
      id,
      command,
      lockVersion: detail.report.lockVersion,
    ),
    versioned: true,
  );

  Future<WriteResult> generate() => _act(
    'generate',
    (detail, key) => _service.generate(organization, id, key),
    versioned: true,
  );

  Future<WriteResult> discard() => _act(
    'discard',
    (detail, key) => _service.discard(organization, id, key),
    versioned: true,
  );

  Future<WriteResult> publish() => _act(
    'publish',
    (detail, key) => _service.publish(organization, id, key),
    versioned: true,
  );

  Future<WriteResult> schedule(DateTime when) => _act(
    'schedule|${when.toUtc().toIso8601String()}',
    (detail, key) =>
        _service.publish(organization, id, key, scheduledFor: when),
    versioned: true,
  );

  Future<WriteResult> unschedule() => _act(
    'unschedule',
    (_, _) => _service.unschedule(organization, id),
    versioned: true,
  );

  Future<WriteResult> rectify(String reason) {
    _rectificationId = null;
    return _act('rectify|$reason', (detail, key) async {
      _rectificationId = await _service.rectify(organization, id, reason, key);
    });
  }

  /// La `lock_version` fait partie de la demande des actions versionnées : une
  /// fiche relue change la clé. Après un succès, ou un 409 (fiche modifiée
  /// entre-temps), la fiche est relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(ReportDetail detail, String key) send, {
    bool versioned = false,
  }) async {
    final detail = state.dataOrNull;
    if (detail == null) return const WriteIgnored();
    final result = await write(
      versioned ? '$fingerprint|${detail.report.lockVersion}' : fingerprint,
      (key) => send(detail, key),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
