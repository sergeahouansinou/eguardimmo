import '../../../../core/state/async_view_model.dart';
import '../models/mandate.dart';
import '../models/mandates_access.dart';
import '../services/mandates_service.dart';

/// Tous les mandats de l'agence, archivés compris : l'archivage est un filtre
/// d'affichage, pas deux listes à ouvrir séparément.
class MandatesListViewModel(
  final MandatesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<Mandate>> {
  @override
  Future<List<Mandate>> fetch() async {
    final lists = await Future.wait([
      _service.list(organization, archived: false),
      _service.list(organization, archived: true),
    ]);
    return [...lists[0], ...lists[1]];
  }
}

class MandatesAccessViewModel(
  final MandatesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<MandatesAccess> {
  @override
  Future<MandatesAccess> fetch() => _service.access(organization);
}
