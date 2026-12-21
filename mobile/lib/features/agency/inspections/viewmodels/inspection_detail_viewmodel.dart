import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_detail.dart';
import '../services/agency_inspections_service.dart';

class InspectionDetailViewModel(
  final AgencyInspectionsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<InspectionDetail>
    with IdempotentWrites<InspectionDetail> {
  @override
  Future<InspectionDetail> fetch() async {
    final inspection = await _service.inspection(organization, id);
    final siblings = await _service.rows(
      organization,
      leaseId: inspection.leaseId,
    );
    final remarks = await _service.remarks(organization, id);
    final other = InspectionDetail.pickCounterpart(inspection, siblings);
    return InspectionDetail(
      inspection: inspection,
      context: siblings.where((row) => row.id == id).firstOrNull,
      leaseInspections: siblings,
      counterpart: other == null
          ? null
          : await _service.inspection(organization, other.id),
      remarks: remarks,
    );
  }

  Future<WriteResult> update(InspectionMeta meta) => _act(
    'update|${meta.performedOn}|${meta.performer.key}|${meta.exitMatchesEntry}|${meta.signatories.map((s) => '${s.name}/${s.capacity}/${s.date}').join(';')}',
    (inspection) => _service.update(
      organization,
      id,
      meta,
      lockVersion: inspection.lockVersion,
    ),
  );

  Future<WriteResult> publish() =>
      _act('publish', (_) => _service.publish(organization, id));

  Future<WriteResult> answer(String remarkId, RemarkAnswerCommand command) =>
      _act(
        'answer|$remarkId|${command.answer.key}|${command.body}',
        (_) => _service.answerRemark(organization, remarkId, command),
        versioned: false,
      );

  /// Après un succès ou un 409 (fiche modifiée entre-temps), la fiche est
  /// relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(Inspection inspection) send, {
    bool versioned = true,
  }) async {
    final detail = state.dataOrNull;
    if (detail == null) return const WriteIgnored();
    final version = versioned ? '|${detail.inspection.lockVersion}' : '';
    final result = await write(
      '$fingerprint$version',
      (_) => send(detail.inspection),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
