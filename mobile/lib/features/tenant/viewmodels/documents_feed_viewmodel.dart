import '../../../core/state/async_view_model.dart';
import '../models/document_entry.dart';
import '../services/tenant_leases_service.dart';
import '../services/tenant_rent_service.dart';

/// Toutes les pièces du locataire dans une seule liste, du plus récent au plus ancien.
class DocumentsFeedViewModel(
  final TenantLeasesService _leases,
  final TenantRentService _rent, {
  super.logger,
}) extends AsyncViewModel<List<DocumentEntry>> {
  @override
  Future<List<DocumentEntry>> fetch() async {
    final leases = await _leases.leases();
    final groups = await Future.wait([
      for (final lease in leases) ...[
        _leases
            .documents(lease.id)
            .then((l) => [for (final d in l) DocumentEntry.lease(lease.id, d)]),
        _leases
            .insuranceSubmissions(lease.id)
            .then((l) => [for (final s in l) DocumentEntry.fromInsurance(s)]),
      ],
      _rent.receipts().then(
        (l) => [for (final r in l) DocumentEntry.fromReceipt(r)],
      ),
      _leases.inspections().then(
        (l) => [for (final i in l) DocumentEntry.fromInspection(i)],
      ),
    ]);
    return [for (final group in groups) ...group]
      ..sort((a, b) => b.date.compareTo(a.date));
  }
}
