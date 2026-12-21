import '../../../../core/state/async_view_model.dart';
import '../models/emergency_draft.dart';
import '../models/form_references.dart';
import '../services/maintenance_catalog_service.dart';
import 'unit_context_loading.dart';

class const EmergencyReferences({
  required final List<NatureTerm> natures,
  required final List<EmergencySupplier> suppliers,
  required final String currency,
}) {}

class EmergencyFormViewModel(
  @override final MaintenanceCatalogService catalog,
  @override final String organization, {
  super.logger,
}) extends AsyncViewModel<EmergencyReferences>
    with UnitContextLoading<EmergencyReferences> {
  @override
  Future<EmergencyReferences> fetch() async {
    final results = await (
      catalog.natures(organization),
      catalog.activeSuppliers(organization),
      catalog.currency(organization),
    ).wait;
    return EmergencyReferences(
      natures: results.$1,
      suppliers: results.$2,
      currency: results.$3,
    );
  }
}
