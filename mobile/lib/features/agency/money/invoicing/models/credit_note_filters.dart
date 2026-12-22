import 'credit_note_entry.dart';

enum CreditTypeFilter(final String label) {
  all('Tous'),
  full('Total'),
  partial('Partiel');

  bool accepts(CreditNoteEntry entry) => switch (this) {
    all => true,
    full => entry.isFull,
    partial => !entry.isFull,
  };
}

enum CreditSendFilter(final String label) {
  all('Tous'),
  sent('Envoyé'),
  unsent('Non envoyé');

  bool accepts(CreditNoteEntry entry) => switch (this) {
    all => true,
    sent => entry.isSent,
    unsent => !entry.isSent,
  };
}

/// Recherche et filtres locaux du registre des avoirs : tous les avoirs sont
/// chargés, le tri porte sur la date d'émission.
class const CreditNoteFilters({
  final String query = '',
  final CreditTypeFilter type = CreditTypeFilter.all,
  final CreditSendFilter sending = CreditSendFilter.all,
  final bool newestFirst = true,
}) {
  int get activeCount =>
      (type == CreditTypeFilter.all ? 0 : 1) +
      (sending == CreditSendFilter.all ? 0 : 1) +
      (newestFirst ? 0 : 1);

  CreditNoteFilters copyWith({
    String? query,
    CreditTypeFilter? type,
    CreditSendFilter? sending,
    bool? newestFirst,
  }) => CreditNoteFilters(
    query: query ?? this.query,
    type: type ?? this.type,
    sending: sending ?? this.sending,
    newestFirst: newestFirst ?? this.newestFirst,
  );

  List<CreditNoteEntry> apply(List<CreditNoteEntry> entries) {
    final needle = query.trim().toLowerCase();
    bool found(CreditNoteEntry entry) =>
        needle.isEmpty ||
        [
          entry.row.number,
          entry.origin.title,
          entry.row.recipientName,
        ].any((text) => (text ?? '').toLowerCase().contains(needle));
    final kept = [
      for (final entry in entries)
        if (found(entry) && type.accepts(entry) && sending.accepts(entry))
          entry,
    ];
    int day(CreditNoteEntry a, CreditNoteEntry b) {
      final left = a.row.issuedOn;
      final right = b.row.issuedOn;
      if (left == null || right == null) return left == right ? 0 : 1;
      return newestFirst ? right.compareTo(left) : left.compareTo(right);
    }

    return kept..sort(day);
  }
}
