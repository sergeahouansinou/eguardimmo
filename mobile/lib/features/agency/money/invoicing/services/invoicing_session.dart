import 'invoicing_lookup_service.dart';
import 'invoicing_service.dart';

/// Agence active et services de facturation de la page ouverte : fournis par
/// les routes, lus par les feuilles de sélection.
class const InvoicingSession({
  required final String organization,
  required final InvoicingService service,
  required final InvoicingLookupService lookup,
}) {}
