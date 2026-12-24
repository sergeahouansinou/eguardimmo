import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_overview.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../models/payment_credit_input.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Factures d'une sélection : statut et recherche sont envoyés au serveur,
/// l'affinage par statut de ligne (Émise, Partielle) se fait ici. Les actions
/// de la liste (émettre, abandonner, envoyer, annuler) sont des écritures
/// protégées ; la liste est relue après chacune.
class InvoicesViewModel(
  final InvoicingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<InvoiceOverview>
    with IdempotentWrites<InvoiceOverview> {
  InvoiceQuery _query = const InvoiceQuery();
  InvoiceDetail? _creditNote;
  InvoiceDetail? _issued;
  InvoiceOverview? _overview;

  InvoiceQuery get query => _query;

  /// Dernier aperçu reçu : les indicateurs restent affichés pendant qu'une
  /// recherche ou un autre statut se charge.
  InvoiceOverview? get overview => _overview;

  /// Avoir émis par la dernière annulation de facture.
  InvoiceDetail? get creditNote => _creditNote;

  /// Facture numérotée par la dernière émission.
  InvoiceDetail? get issued => _issued;

  List<InvoiceRow> get rows => [
    for (final row in state.dataOrNull?.rows ?? const <InvoiceRow>[])
      if (_query.scope.accepts(row)) row,
  ];

  InvoiceRow? rowOf(String id) {
    for (final row in rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  @override
  Future<InvoiceOverview> fetch() async =>
      _overview = await _service.overview(organization, _query);

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<void> selectScope(InvoiceScope next) =>
      _apply(_query.copyWith(scope: next));

  Future<void> search(String text) => _apply(_query.copyWith(search: text));

  Future<void> _apply(InvoiceQuery next) {
    if (next.scope == _query.scope && next.search == _query.search) {
      return Future.value();
    }
    _query = next;
    return load(keepPrevious: false);
  }

  Future<WriteResult> issue(String id) => _act('issue|$id', (key) async {
    _issued = await _service.issue(organization, id, idempotencyKey: key);
  });

  Future<WriteResult> discard(String id) => _act(
    'discard|$id',
    (key) => _service.discard(organization, id, idempotencyKey: key),
  );

  Future<WriteResult> send(String id) => _act(
    'send|$id',
    (key) => _service.send(organization, id, idempotencyKey: key),
  );

  /// Une facture jamais réglée s'annule par un avoir total motivé : elle
  /// n'est jamais supprimée.
  Future<WriteResult> cancel(String id, String reason) =>
      _act('cancel|$id|$reason', (key) async {
        _creditNote = await _service.issueCreditNote(
          organization,
          id,
          CreditNoteInput(reason: reason, full: true),
          idempotencyKey: key,
        );
      });

  Future<DownloadedFile> pdf(String id) => _service.pdf(organization, id);

  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(String key) send,
  ) async {
    final result = await write(fingerprint, send);
    if (result is WriteDone) await load();
    return result;
  }
}
