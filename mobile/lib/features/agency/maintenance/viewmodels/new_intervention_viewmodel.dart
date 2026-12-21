import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../models/intervention_commands.dart';
import '../../services/agency_maintenance_service.dart';
import '../models/form_references.dart';
import '../services/maintenance_catalog_service.dart';
import 'unit_context_loading.dart';

class NewInterventionViewModel(
  @override final MaintenanceCatalogService catalog,
  final AgencyMaintenanceService _service,
  @override final String organization, {
  super.logger,
}) extends AsyncViewModel<List<NatureTerm>>
    with
        IdempotentWrites<List<NatureTerm>>,
        UnitContextLoading<List<NatureTerm>> {
  String? _createdId;

  String? get createdId => _createdId;

  @override
  Future<List<NatureTerm>> fetch() => catalog.natures(organization);

  Future<WriteResult> create(NewIntervention command) =>
      write('create|${command.fingerprint}', (key) async {
        final detail = await _service.create(
          organization,
          command,
          idempotencyKey: key,
        );
        _createdId = detail.id;
      });
}
