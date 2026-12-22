import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../models/catalog_models.dart';
import '../services/invoicing_lookup_service.dart';
import 'invoicing_errors.dart';

/// Recherche d'un destinataire sur le serveur (nom, e-mail, téléphone).
class PartySearchViewModel(
  final InvoicingLookupService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<PartySummary>> {
  String _query = '';

  String get query => _query;

  @override
  Future<List<PartySummary>> fetch() =>
      _service.searchParties(organization, _query);

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<void> search(String text) {
    if (text == _query) return Future.value();
    _query = text;
    return load(keepPrevious: false);
  }
}
