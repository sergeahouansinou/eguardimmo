import '../../../../core/routes/route_args.dart';
import '../money_route_names.dart';

/// Écrans de détail de la facturation ; les entrées sont `MoneyRoutes`.
/// `invoice` et `creditNote` reçoivent `ResourceArgs(id)`. Le formulaire de
/// facture reçoit `ResourceArgs(brouillon)` pour modifier, aucun argument pour
/// créer ; le formulaire d'avoir accepte `ResourceArgs(facture)` pour
/// présélectionner la facture, aucun argument sinon.
abstract final class InvoicingRoutes() {
  static const invoice = '${MoneyRoutes.invoices}/detail';
  static const invoiceForm = '${MoneyRoutes.invoices}/formulaire';
  static const creditNote = '${MoneyRoutes.creditNotes}/detail';
  static const creditNoteForm = '${MoneyRoutes.creditNotes}/nouveau';
}

/// Fiche ouverte pour saisir un règlement : la feuille s'ouvre à l'arrivée.
class const PayInvoiceArgs(super.id) extends ResourceArgs {}
