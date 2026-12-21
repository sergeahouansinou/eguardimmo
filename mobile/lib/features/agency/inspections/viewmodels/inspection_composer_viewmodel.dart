import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../models/portfolio.dart';
import '../../services/agency_service.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../services/agency_inspections_service.dart';

/// Enregistrement d'un état des lieux : les baux proposés (hors brouillons)
/// et l'envoi du PDF. `client_id` est la clé d'idempotence du serveur : un
/// renvoi après une coupure ne crée pas de doublon.
class InspectionComposerViewModel(
  final AgencyInspectionsService _service,
  final AgencyService _agency,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<AgencyLease>>
    with IdempotentWrites<List<AgencyLease>> {
  Inspection? _created;

  Inspection? get created => _created;

  @override
  Future<List<AgencyLease>> fetch() async => [
    for (final lease in await _agency.leases(organization))
      if (lease.phase != AgencyLeasePhase.draft) lease,
  ];

  Future<WriteResult> record(
    String leaseId,
    InspectionMeta meta,
    InspectionPdf pdf,
  ) => write(
    'record|$leaseId|${meta.kind.key}|${meta.performedOn}|${meta.performer.key}|${meta.exitMatchesEntry}|${meta.signatories.map((s) => '${s.name}/${s.capacity}/${s.date}').join(';')}|${pdf.fingerprint}',
    (key) async {
      _created = await _service.record(
        organization,
        leaseId,
        meta,
        pdf,
        clientId: key,
      );
    },
  );
}
