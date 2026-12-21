import '../../../../core/state/async_view_model.dart';
import '../../models/agency_intervention.dart';
import '../models/supplier_invoice.dart';
import '../services/suppliers_service.dart';

/// Interventions confiées à un prestataire : le serveur filtre sur
/// l'identifiant de la partie, pas sur celui du profil.
class SupplierInterventionsViewModel(
  final SuppliersService _service,
  final String organization,
  final String partyId, {
  super.logger,
}) extends AsyncViewModel<List<AgencyIntervention>> {
  @override
  Future<List<AgencyIntervention>> fetch() =>
      _service.interventions(organization, partyId);
}

class SupplierInvoicesViewModel(
  final SuppliersService _service,
  final String organization,
  final String partyId, {
  super.logger,
}) extends AsyncViewModel<SupplierInvoices> {
  @override
  Future<SupplierInvoices> fetch() async => _service.invoices(
    organization,
    await _service.interventions(organization, partyId),
  );
}
