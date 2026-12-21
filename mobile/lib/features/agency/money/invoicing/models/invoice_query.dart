import '../../../../../core/utils/formatters.dart';

/// Sélection de statut envoyée au serveur : l'onglet de l'aperçu (`tab`) ou
/// l'état exact (`state`) pour les pièces annulées et les avoirs.
enum InvoiceScope(final String label, final String? tab, final String? state) {
  all('Toutes', 'all', null),
  draft('Brouillons', 'draft', null),
  sent('En cours', 'sent', null),
  overdue('En retard', 'overdue', null),
  paid('Payées', 'paid', null),
  cancelled('Annulées', null, 'cancelled'),
  creditNote('Avoirs', null, 'credit_note');

  static const invoiceTabs = [all, draft, sent, overdue, paid, cancelled];
}

class const InvoicePeriod({final DateTime? from, final DateTime? to}) {
  bool get isEmpty => from == null && to == null;

  bool get isValid => from == null || to == null || !to!.isBefore(from!);

  @override
  bool operator ==(Object other) =>
      other is InvoicePeriod && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

class const InvoiceQuery({
  final InvoiceScope scope = InvoiceScope.all,
  final String search = '',
  final InvoicePeriod period = const InvoicePeriod(),
}) {
  InvoiceQuery copyWith({
    InvoiceScope? scope,
    String? search,
    InvoicePeriod? period,
  }) => InvoiceQuery(
    scope: scope ?? this.scope,
    search: search ?? this.search,
    period: period ?? this.period,
  );

  Map<String, Object?> toQuery() => {
    'tab': ?scope.tab,
    'state': ?scope.state,
    if (search.trim().isNotEmpty) 'q': search.trim(),
    if (period.from case final from?) 'from': Formatters.isoDate(from),
    if (period.to case final to?) 'to': Formatters.isoDate(to),
  };
}
