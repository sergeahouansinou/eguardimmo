import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/credit_note_entry.dart';
import '../models/draft_input.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_overview.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../models/payment_credit_input.dart';

/// Factures et avoirs d'une agence : chaque appel vise `/org/{organisation}`.
/// Les écritures portent la clé d'idempotence en en-tête et, quand la route
/// l'exige, dans le corps. Le serveur chiffre, numérote et statue.
class const InvoicingService(final ApiClient _api) {
  static const pageSize = 100;
  static const maxPages = 10;
  static const tooManyMessage =
      'Trop de pièces pour cette sélection : affinez par statut, période '
      'ou recherche.';

  Future<InvoiceOverview> overview(
    String organization,
    InvoiceQuery query,
  ) async {
    final first = await _overviewPage(organization, query, 1);
    final rows = [...first.rows];
    if (first.lastPage > maxPages) {
      throw const ListTruncatedException(message: tooManyMessage);
    }
    for (var page = 2; page <= first.lastPage; page++) {
      rows.addAll((await _overviewPage(organization, query, page)).rows);
    }
    return first.withRows(rows);
  }

  /// Devise de l'agence, lue sur les indicateurs de l'aperçu.
  Future<String> currency(String organization) async => (await _overviewPage(
    organization,
    const InvoiceQuery(),
    1,
    perPage: 1,
  )).currency;

  Future<InvoiceOverview> _overviewPage(
    String organization,
    InvoiceQuery query,
    int page, {
    int perPage = pageSize,
  }) async => InvoiceOverview.fromJson(
    Json.object(
      await _api.get(
        '${_base(organization)}/invoices/overview',
        query: {...query.toQuery(), 'page': page, 'per_page': perPage},
      ),
      'aperçu des factures',
    ),
  );

  Future<InvoiceDetail> invoice(String organization, String id) async =>
      InvoiceDetail.fromJson(
        Json.data(await _api.get(_invoicePath(organization, id)), 'facture'),
      );

  /// Avoirs émis d'un destinataire, relus un à un pour disposer de leurs
  /// lignes ; le serveur ne sait pas filtrer par facture d'origine.
  Future<List<InvoiceDetail>> creditNotesOf(
    String organization,
    InvoiceDetail origin,
  ) async {
    final ids = await CursorPages.collect<String>((cursor) async {
      final page = CursorPages.parse<Map<String, Object?>>(
        await _api.get(
          '${_base(organization)}/invoices',
          query: {
            'kind': 'credit_note',
            'party': origin.recipientPartyId,
            'per_page': pageSize,
            'cursor': ?cursor,
          },
        ),
        'avoirs',
        (entry) => entry,
      );
      return (
        items: [
          for (final entry in page.items)
            if (Json.stringOrNull(entry, 'credited_invoice_id') == origin.id &&
                !_unissued.contains(Json.string(entry, 'status')))
              Json.string(entry, 'id'),
        ],
        nextCursor: page.nextCursor,
      );
    });
    return [for (final id in ids) await invoice(organization, id)];
  }

  /// Avoirs émis avec leur motif et leur facture d'origine : l'aperçu donne
  /// montants et destinataires, la liste des avoirs le motif et l'origine,
  /// chaque facture d'origine n'est lue qu'une fois.
  Future<({List<CreditNoteEntry> entries, Money totalGross})> creditNotes(
    String organization,
  ) async {
    final overview = await this.overview(
      organization,
      const InvoiceQuery(scope: InvoiceScope.creditNote),
    );
    final details = await CursorPages.collect<Map<String, Object?>>((
      cursor,
    ) async {
      final page = CursorPages.parse<Map<String, Object?>>(
        await _api.get(
          '${_base(organization)}/invoices',
          query: {
            'kind': 'credit_note',
            'per_page': pageSize,
            'cursor': ?cursor,
          },
        ),
        'avoirs',
        (entry) => entry,
      );
      return (items: page.items, nextCursor: page.nextCursor);
    });
    final byId = {for (final entry in details) Json.string(entry, 'id'): entry};
    final originIds = {
      for (final row in overview.rows)
        Json.string(_known(byId, row), 'credited_invoice_id'),
    };
    final origins = {
      for (final origin in await Future.wait([
        for (final id in originIds) invoice(organization, id),
      ]))
        origin.id: CreditedInvoice.of(origin),
    };
    return (
      entries: [
        for (final row in overview.rows)
          CreditNoteEntry(
            row: row,
            reason: Json.stringOrNull(_known(byId, row), 'credit_reason'),
            origin:
                origins[Json.string(_known(byId, row), 'credited_invoice_id')]!,
          ),
      ],
      totalGross: overview.totalGross,
    );
  }

  static Map<String, Object?> _known(
    Map<String, Map<String, Object?>> byId,
    InvoiceRow row,
  ) =>
      byId[row.id] ??
      (throw FormatException('Avoir ${row.id} absent de la liste des avoirs'));

  Future<InvoiceDetail> createDraft(
    String organization,
    DraftInput input, {
    required String idempotencyKey,
  }) async => _detail(
    await _api.post(
      '${_base(organization)}/invoices',
      body: {...input.toJson(), 'idempotency_key': idempotencyKey},
      headers: _headers(idempotencyKey),
    ),
  );

  Future<InvoiceDetail> updateDraft(
    String organization,
    InvoiceDetail draft,
    DraftInput input, {
    required String idempotencyKey,
  }) async => _detail(
    await _api.patch(
      _invoicePath(organization, draft.id),
      body: {...input.toJson(), 'lock_version': draft.lockVersion},
      headers: _headers(idempotencyKey),
    ),
  );

  Future<void> discard(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_invoicePath(organization, id)}/discard',
      headers: _headers(idempotencyKey),
    );
  }

  Future<InvoiceDetail> issue(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async => _detail(
    await _api.post(
      '${_invoicePath(organization, id)}/issue',
      headers: _headers(idempotencyKey),
    ),
  );

  /// Le serveur envoie le PDF figé à l'adresse e-mail principale du
  /// destinataire : la route n'accepte ni adresse ni message.
  Future<void> send(
    String organization,
    String id, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_invoicePath(organization, id)}/send',
      headers: _headers(idempotencyKey),
    );
  }

  Future<void> recordPayment(
    String organization,
    String id,
    PaymentInput input, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_invoicePath(organization, id)}/payments',
      body: {...input.toJson(), 'idempotency_key': idempotencyKey},
      headers: _headers(idempotencyKey),
    );
  }

  Future<void> cancelPayment(
    String organization,
    String paymentId, {
    required String idempotencyKey,
  }) async {
    await _api.post(
      '${_base(organization)}/invoice-payments/${PathIds.uuid(paymentId)}'
      '/cancel',
      headers: _headers(idempotencyKey),
    );
  }

  Future<InvoiceDetail> issueCreditNote(
    String organization,
    String invoiceId,
    CreditNoteInput input, {
    required String idempotencyKey,
  }) async => _detail(
    await _api.post(
      '${_invoicePath(organization, invoiceId)}/credit-notes',
      body: {...input.toJson(), 'idempotency_key': idempotencyKey},
      headers: _headers(idempotencyKey),
    ),
  );

  Future<DownloadedFile> pdf(String organization, String id) => _api.fetchFile(
    '${_invoicePath(organization, id)}/pdf',
    allowedContentTypes: ApiClient.pdfContentTypes,
  );

  static const _unissued = {'draft', 'discarded'};

  static Map<String, String> _headers(String key) => {'Idempotency-Key': key};

  static InvoiceDetail _detail(Object? body) =>
      InvoiceDetail.fromJson(Json.data(body, 'facture'));

  String _base(String organization) => '/org/${PathIds.segment(organization)}';

  String _invoicePath(String organization, String id) =>
      '${_base(organization)}/invoices/${PathIds.uuid(id)}';
}
