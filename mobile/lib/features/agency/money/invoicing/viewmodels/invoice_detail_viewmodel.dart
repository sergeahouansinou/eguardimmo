import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/catalog_models.dart';
import '../models/invoice_detail.dart';
import '../models/payment_credit_input.dart';
import '../services/invoicing_lookup_service.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Une facture avec ce qui l'entoure : destinataire et avoirs émis sur elle.
class const InvoiceFile({
  required final InvoiceDetail invoice,
  required final List<InvoiceDetail> creditNotes,
  final PartyContact? recipient,
}) {
  Money get credited => Money(
    creditNotes.fold(0, (sum, note) => sum + note.totalGross.minor),
    invoice.currency,
  );
}

class InvoiceDetailViewModel(
  final InvoicingService _service,
  final InvoicingLookupService _lookup,
  final String organization,
  final String invoiceId, {
  super.logger,
}) extends AsyncViewModel<InvoiceFile> with IdempotentWrites<InvoiceFile> {
  InvoiceDetail? _creditNote;

  /// Avoir émis par la dernière annulation de la facture.
  InvoiceDetail? get creditNote => _creditNote;

  @override
  Future<InvoiceFile> fetch() async {
    final invoice = await _service.invoice(organization, invoiceId);
    final creditNotes = invoice.isDraft
        ? const <InvoiceDetail>[]
        : await _service.creditNotesOf(organization, invoice);
    return InvoiceFile(
      invoice: invoice,
      creditNotes: creditNotes,
      recipient: await _recipient(invoice.recipientPartyId),
    );
  }

  Future<PartyContact?> _recipient(String id) async {
    try {
      return await _lookup.party(organization, id);
    } on ApiException catch (error) {
      if (error.isNotFound || error.isForbidden) return null;
      rethrow;
    }
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<WriteResult> issue() => _act('issue', (key) async {
    await _service.issue(organization, invoiceId, idempotencyKey: key);
  });

  Future<WriteResult> discard() => write(
    'discard',
    (key) => _service.discard(organization, invoiceId, idempotencyKey: key),
  );

  Future<WriteResult> send() => _act(
    'send',
    (key) => _service.send(organization, invoiceId, idempotencyKey: key),
  );

  Future<WriteResult> recordPayment(PaymentInput input) => _act(
    'payment|${input.fingerprint}',
    (key) => _service.recordPayment(
      organization,
      invoiceId,
      input,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> cancelPayment(String paymentId) => _act(
    'cancel|$paymentId',
    (key) =>
        _service.cancelPayment(organization, paymentId, idempotencyKey: key),
  );

  /// Annulation d'une facture non réglée : avoir total motivé.
  Future<WriteResult> cancelInvoice(String reason) =>
      _act('cancel-invoice|$reason', (key) async {
        _creditNote = await _service.issueCreditNote(
          organization,
          invoiceId,
          CreditNoteInput(reason: reason, full: true),
          idempotencyKey: key,
        );
      });

  Future<DownloadedFile> pdf() => _service.pdf(organization, invoiceId);

  Future<WriteResult> _act(
    String fingerprint,
    Future<void> Function(String key) send,
  ) async {
    final result = await write(fingerprint, send);
    if (result is WriteDone) await load();
    return result;
  }
}
