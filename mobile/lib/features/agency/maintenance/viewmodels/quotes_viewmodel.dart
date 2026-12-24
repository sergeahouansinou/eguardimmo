import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/viewmodels/parallel_reads.dart';
import '../models/quote_listing.dart';
import '../services/agency_interventions_service.dart';
import '../services/maintenance_catalog_service.dart';

enum QuoteScope(final String label, final List<String> statuses) {
  toHandle('À traiter', ['received', 'submitted']),
  accepted('Acceptés', ['accepted']),
  refused('Refusés', ['refused']),
  all('Tous', []),
}

class const QuotesData({
  required final List<QuoteListing> quotes,
  required final Map<String, String> supplierNames,
}) {
  String supplierOf(QuoteListing quote) =>
      supplierNames[quote.supplierPartyId] ?? 'Prestataire';
}

class QuotesViewModel(
  final AgencyInterventionsService _service,
  final MaintenanceCatalogService _catalog,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<QuotesData> {
  QuoteScope _scope = QuoteScope.toHandle;

  QuoteScope get scope => _scope;

  Future<void> select(QuoteScope scope) {
    if (scope == _scope) return Future.value();
    _scope = scope;
    return load(keepPrevious: false);
  }

  @override
  Future<QuotesData> fetch() async {
    final results = await (
      _service.quotes(organization, statuses: _scope.statuses),
      _catalog.supplierNames(organization),
    ).read;
    return QuotesData(quotes: results.$1, supplierNames: results.$2);
  }
}

class QuoteSubmissionViewModel(
  final AgencyInterventionsService _service,
  final String organization,
  final String quoteId, {
  super.logger,
}) extends AsyncViewModel<QuoteSubmission>
    with IdempotentWrites<QuoteSubmission> {
  @override
  Future<QuoteSubmission> fetch() => _service.submission(organization, quoteId);

  Future<WriteResult> submit() async {
    final submission = state.dataOrNull;
    if (submission == null) return const WriteIgnored();
    final result = await write(
      'submit|$quoteId',
      (key) => _service.submitQuote(
        organization,
        submission.interventionId,
        quoteId,
        idempotencyKey: key,
      ),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
