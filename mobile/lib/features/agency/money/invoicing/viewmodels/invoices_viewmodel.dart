import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../models/invoice_overview.dart';
import '../models/invoice_query.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Pièces d'une sélection : statut, période et recherche sont envoyés au
/// serveur ; l'affichage (tri, présentation) reste local à l'écran.
class InvoicesViewModel(
  final InvoicingService _service,
  final String organization, {
  final InvoiceScope scope = InvoiceScope.all,
  super.logger,
}) extends AsyncViewModel<InvoiceOverview> {
  late InvoiceQuery _query = InvoiceQuery(scope: scope);

  InvoiceQuery get query => _query;

  @override
  Future<InvoiceOverview> fetch() => _service.overview(organization, _query);

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<void> selectScope(InvoiceScope next) =>
      _apply(_query.copyWith(scope: next));

  Future<void> search(String text) => _apply(_query.copyWith(search: text));

  Future<void> setPeriod(InvoicePeriod period) =>
      _apply(_query.copyWith(period: period));

  Future<void> _apply(InvoiceQuery next) {
    if (next.scope == _query.scope &&
        next.search == _query.search &&
        next.period == _query.period) {
      return Future.value();
    }
    _query = next;
    return load(keepPrevious: false);
  }
}
