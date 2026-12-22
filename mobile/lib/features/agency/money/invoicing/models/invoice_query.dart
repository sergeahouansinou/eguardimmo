import 'invoice_enums.dart';
import 'invoice_row.dart';

/// Sélection de statut : la partie que le serveur sait filtrer (`tab` de
/// l'aperçu ou `state` exact) puis le tri fin sur le statut de la ligne,
/// car l'aperçu ne distingue ni « Émise » ni « Partielle ».
enum InvoiceScope(final String label, final String? tab, final String? state) {
  all('Tous', 'all', null),
  draft('Brouillon', 'draft', null),
  issued('Émise', 'all', null),
  partiallyPaid('Partielle', 'all', null),
  paid('Payée', 'paid', null),
  overdue('En retard', 'overdue', null),
  cancelled('Annulée', null, 'cancelled'),
  creditNote('Avoirs', null, 'credit_note');

  static const invoiceFilters = [
    all,
    draft,
    issued,
    partiallyPaid,
    paid,
    overdue,
    cancelled,
  ];

  bool accepts(InvoiceRow row) => switch (this) {
    creditNote => row.kind == InvoiceKind.creditNote,
    issued =>
      row.kind == InvoiceKind.invoice && row.status == InvoiceStatus.issued,
    partiallyPaid =>
      row.kind == InvoiceKind.invoice &&
          row.status == InvoiceStatus.partiallyPaid,
    _ => row.kind == InvoiceKind.invoice,
  };
}

class const InvoiceQuery({
  final InvoiceScope scope = InvoiceScope.all,
  final String search = '',
}) {
  InvoiceQuery copyWith({InvoiceScope? scope, String? search}) =>
      InvoiceQuery(scope: scope ?? this.scope, search: search ?? this.search);

  Map<String, Object?> toQuery() => {
    'tab': ?scope.tab,
    'state': ?scope.state,
    if (search.trim().isNotEmpty) 'q': search.trim(),
  };
}
