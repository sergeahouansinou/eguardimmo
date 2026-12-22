import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_detail.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../../services/agency_maintenance_service.dart';
import '../models/journal_detail.dart';
import '../services/maintenance_catalog_service.dart';

class JournalDetailViewModel(
  final AgencyMaintenanceService _service,
  final MaintenanceCatalogService _catalog,
  final AppClock _clock,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<JournalDetail> with IdempotentWrites<JournalDetail> {
  static const completionNote = 'Travaux terminés.';
  static const noInvoiceReason = 'Clôturée sans facture.';

  @override
  Future<JournalDetail> fetch() async {
    final (detail, natures) = await (
      _service.intervention(organization, id),
      _catalog.natures(organization),
    ).read;
    final natureId = detail.summary.natureTermId;
    return JournalDetail(
      detail: detail,
      natureLabel:
          [
            for (final nature in natures)
              if (nature.id == natureId) nature.label,
          ].firstOrNull ??
          'Autre',
    );
  }

  Future<WriteResult> run(JournalAction action) async {
    final detail = state.dataOrNull?.detail;
    if (detail == null) return const WriteIgnored();
    final lock = detail.lockVersion;
    final result = await write('${action.name}:$id:$lock', (key) {
      final today = _clock.now();
      return switch (action) {
        JournalAction.start => _service.start(
          organization,
          id,
          lockVersion: lock,
          idempotencyKey: key,
        ),
        JournalAction.complete => _service.complete(
          organization,
          id,
          CompleteCommand(
            completedOn: DateTime(today.year, today.month, today.day),
            note: completionNote,
          ),
          lockVersion: lock,
          idempotencyKey: key,
        ),
        JournalAction.close => _service.close(
          organization,
          id,
          CloseCommand(
            noInvoiceReason: detail.hasLiveInvoice ? '' : noInvoiceReason,
          ),
          lockVersion: lock,
          idempotencyKey: key,
        ),
        JournalAction.reopen => _service.reopen(
          organization,
          id,
          lockVersion: lock,
          idempotencyKey: key,
        ),
        JournalAction.cancel => _service.cancel(
          organization,
          id,
          lockVersion: lock,
          idempotencyKey: key,
        ),
      };
    });
    return _reloaded(result);
  }

  Future<WriteResult> setChecked(ChecklistItem item, bool done) async {
    final result = await write('check:$id:${item.id}:$done', (_) async {
      await _service.setChecklistItem(organization, id, item.id, done: done);
    });
    return _reloaded(result);
  }

  Future<WriteResult> _reloaded(WriteResult result) async {
    final stale = result is WriteRefused && result.status == 409;
    if (result is WriteDone || stale) await load();
    return result;
  }
}
