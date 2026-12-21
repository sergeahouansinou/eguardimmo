import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../models/catalog_models.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../services/invoicing_lookup_service.dart';
import '../services/invoicing_service.dart';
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

/// Factures sur lesquelles un avoir peut être émis : émises, partiellement
/// payées ou payées ; le serveur reste juge au moment de l'émission.
class CreditableInvoicesViewModel(
  final InvoicingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<InvoiceRow>> {
  String _query = '';

  @override
  Future<List<InvoiceRow>> fetch() async {
    final overview = await _service.overview(
      organization,
      InvoiceQuery(search: _query),
    );
    return [
      for (final row in overview.rows)
        if (row.kind == InvoiceKind.invoice &&
            row.status.isCreditable &&
            (row.outstanding?.minor ?? 0) > 0)
          row,
    ];
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<void> search(String text) {
    if (text == _query) return Future.value();
    _query = text;
    return load(keepPrevious: false);
  }
}
