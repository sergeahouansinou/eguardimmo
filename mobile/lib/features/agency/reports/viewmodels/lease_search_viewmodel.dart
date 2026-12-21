import '../../../../core/state/async_view_model.dart';
import '../services/attestations_service.dart';

/// Recherche d'un bail par référence, locataire ou lot : une page de
/// résultats, `hasMore` dit quand la liste est partielle.
class LeaseSearchViewModel(
  final AttestationsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<LeaseSearch> {
  String _query = '';

  String get query => _query;

  @override
  Future<LeaseSearch> fetch() => _service.searchLeases(organization, _query);

  Future<void> search(String query) {
    _query = query;
    return load(keepPrevious: false);
  }
}
