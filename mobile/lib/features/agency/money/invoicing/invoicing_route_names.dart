import '../money_route_names.dart';

/// Écrans de détail de la facturation ; les entrées sont `MoneyRoutes`.
/// Le formulaire de facture reçoit `ResourceArgs(brouillon)` pour modifier,
/// aucun argument pour créer ; le formulaire d'avoir reçoit la facture.
abstract final class InvoicingRoutes() {
  static const invoice = '${MoneyRoutes.invoices}/detail';
  static const invoiceForm = '${MoneyRoutes.invoices}/formulaire';
  static const creditNote = '${MoneyRoutes.creditNotes}/detail';
  static const creditNoteForm = '${MoneyRoutes.creditNotes}/nouveau';
}
