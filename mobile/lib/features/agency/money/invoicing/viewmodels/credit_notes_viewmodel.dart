import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/credit_note_entry.dart';
import '../models/credit_note_filters.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Registre des avoirs : tout est chargé puis recherché et filtré ici, la
/// facture d'origine n'étant pas cherchable côté serveur.
class CreditNotesViewModel(
  final InvoicingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<CreditNoteEntry>>
    with IdempotentWrites<List<CreditNoteEntry>> {
  CreditNoteFilters _filters = const CreditNoteFilters();
  String _currency = '';

  CreditNoteFilters get filters => _filters;

  List<CreditNoteEntry> get visible =>
      _filters.apply(state.dataOrNull ?? const []);

  Money get visibleTotal => Money(
    visible.fold(0, (sum, entry) => sum + entry.row.totalGross.minor),
    _currency,
  );

  String get currency => _currency;

  @override
  Future<List<CreditNoteEntry>> fetch() async {
    final register = await _service.creditNotes(organization);
    _currency = register.totalGross.currency;
    return register.entries;
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  void filter(CreditNoteFilters next) {
    _filters = next;
    notifySafely();
  }

  Future<WriteResult> send(String id) async {
    final result = await write(
      'send|$id',
      (key) => _service.send(organization, id, idempotencyKey: key),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<DownloadedFile> pdf(String id) => _service.pdf(organization, id);
}
