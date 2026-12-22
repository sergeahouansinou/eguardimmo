import '../../../../../core/models/money.dart';
import 'invoice_detail.dart';
import 'invoice_row.dart';

/// Facture créditée par un avoir : numéro et total lus sur la facture.
class const CreditedInvoice({
  required final String id,
  required final String title,
  required final Money totalGross,
}) {
  factory CreditedInvoice.of(InvoiceDetail invoice) => CreditedInvoice(
    id: invoice.id,
    title: invoice.title,
    totalGross: invoice.totalGross,
  );
}

/// Un avoir du registre : sa ligne d'aperçu, son motif et la facture d'origine.
/// « Total » signifie que l'avoir couvre le TTC de la facture d'origine.
class const CreditNoteEntry({
  required final InvoiceRow row,
  required final CreditedInvoice origin,
  final String? reason,
}) {
  bool get isFull => row.totalGross.minor == origin.totalGross.minor;

  String get typeLabel => isFull ? 'Total' : 'Partiel';

  bool get isSent => row.sentAt != null;
}
