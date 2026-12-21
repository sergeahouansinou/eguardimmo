import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/invoice_detail.dart';
import '../models/payment_credit_input.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Facture à créditer et quantités déjà créditées par ligne (somme des avoirs
/// émis) : indication d'affichage, le serveur contrôle les plafonds.
class const CreditNoteContext({
  required final InvoiceDetail invoice,
  required final Map<String, int> creditedMilli,
}) {
  int remaining(String lineId, int quantityMilli) =>
      quantityMilli - (creditedMilli[lineId] ?? 0);
}

class CreditNoteFormViewModel(
  final InvoicingService _service,
  final String organization,
  final String invoiceId, {
  super.logger,
}) extends AsyncViewModel<CreditNoteContext>
    with IdempotentWrites<CreditNoteContext> {
  InvoiceDetail? _issued;

  InvoiceDetail? get issued => _issued;

  @override
  Future<CreditNoteContext> fetch() async {
    final invoice = await _service.invoice(organization, invoiceId);
    final credited = <String, int>{};
    for (final note in await _service.creditNotesOf(organization, invoice)) {
      for (final line in note.lines) {
        final origin = line.creditedLineId;
        if (origin != null) {
          credited.update(
            origin,
            (sum) => sum + line.quantityMilli,
            ifAbsent: () => line.quantityMilli,
          );
        }
      }
    }
    return CreditNoteContext(invoice: invoice, creditedMilli: credited);
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<WriteResult> issue(CreditNoteInput input) =>
      write('credit|${input.fingerprint}', (key) async {
        _issued = await _service.issueCreditNote(
          organization,
          invoiceId,
          input,
          idempotencyKey: key,
        );
      });
}
