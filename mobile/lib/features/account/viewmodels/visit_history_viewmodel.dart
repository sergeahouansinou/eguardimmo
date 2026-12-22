import '../../../core/state/async_view_model.dart';
import '../models/visit_request.dart';
import '../services/visit_history_service.dart';

/// Maquette 51 : historique des demandes de visite, filtré par statut puis
/// par recherche sur le titre, la ville et l'agence.
class VisitHistoryViewModel(final VisitHistoryService _service, {super.logger})
    extends AsyncViewModel<List<VisitRequest>> {
  @override
  Future<List<VisitRequest>> fetch() => _service.list();

  List<VisitRequest> filtered(VisitStatus? status, String query) {
    final needle = query.trim().toLowerCase();
    return [
      for (final visit in state.dataOrNull ?? const <VisitRequest>[])
        if ((status == null || visit.status == status) &&
            _matches(visit, needle))
          visit,
    ];
  }

  static bool _matches(VisitRequest visit, String needle) {
    if (needle.isEmpty) return true;
    final listing = visit.listing;
    final haystack = [
      listing?.title,
      listing?.city,
      listing?.hostName,
    ].whereType<String>().join(' ').toLowerCase();
    return haystack.contains(needle);
  }
}
