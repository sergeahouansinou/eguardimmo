import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/inspection_detail.dart';
import '../models/inspection_element.dart';
import '../services/agency_inspections_service.dart';

/// Fiche d'un état des lieux (planche 107) : éléments groupés par pièce,
/// filtrés par état, et publication quand l'état est clôturé.
class InspectionDetailViewModel(
  final AgencyInspectionsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<InspectionDetail>
    with IdempotentWrites<InspectionDetail> {
  ElementCondition? _filter;

  ElementCondition? get filter => _filter;

  void selectFilter(ElementCondition? value) {
    _filter = value;
    notifySafely();
  }

  @override
  Future<InspectionDetail> fetch() async {
    final inspection = await _service.inspection(organization, id);
    final siblings = await _service.rows(
      organization,
      leaseId: inspection.leaseId,
    );
    return InspectionDetail(
      inspection: inspection,
      context: siblings.where((row) => row.id == id).firstOrNull,
    );
  }

  /// Après un succès ou un 409 (fiche modifiée entre-temps), la fiche est
  /// relue : l'écran n'affiche que l'état du serveur.
  Future<WriteResult> publish() async {
    final result = await write(
      'publish|$id',
      (_) => _service.publish(organization, id),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
