import '../../../core/state/async_view_model.dart';
import '../models/tenant_lease.dart';
import '../models/tenant_lease_detail.dart';
import '../services/tenant_leases_service.dart';

class TenantLeasesViewModel(final TenantLeasesService _service, {super.logger})
    extends AsyncViewModel<List<TenantLease>> {
  /// Bail à mettre en avant : le bail en cours, sinon le premier renvoyé.
  TenantLease? get current {
    final leases = state.dataOrNull ?? const [];
    return leases
            .where((lease) => lease.phase == LeasePhase.running)
            .firstOrNull ??
        leases.firstOrNull;
  }

  @override
  Future<List<TenantLease>> fetch() => _service.leases();
}

class TenantLeaseDetailViewModel(
  final TenantLeasesService _service,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TenantLeaseDetail> {
  @override
  Future<TenantLeaseDetail> fetch() => _service.lease(id);
}
