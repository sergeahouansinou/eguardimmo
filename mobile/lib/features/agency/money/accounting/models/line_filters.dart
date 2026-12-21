import '../../../../../core/utils/formatters.dart';

enum Lettering(final String key, final String label) {
  all('all', 'Toutes'),
  open('open', 'Non lettrées'),
  matched('matched', 'Lettrées'),
}

enum SideFilter(final String key, final String label) {
  debit('debit', 'Débit'),
  credit('credit', 'Crédit'),
}

enum SearchField(final String key, final String label) {
  all('all', 'Tout'),
  text('label', 'Libellé'),
  reference('reference', 'Pièce'),
  account('account', 'Compte'),
  party('party', 'Tiers'),
  amount('amount', 'Montant'),
}

/// Filtres des lignes de journal : tous sont envoyés au serveur, la liste
/// affichée n'est jamais filtrée localement.
class const LineFilters({
  required final String currency,
  final DateTime? from,
  final DateTime? to,
  final String? accountId,
  final String? partyId,
  final String? leaseId,
  final Set<String> journals = const {},
  final Lettering lettering = Lettering.all,
  final SideFilter? side,
  final int? amountMin,
  final int? amountMax,
  final String query = '',
  final SearchField searchIn = SearchField.all,
}) {
  bool get periodIsInvalid => from != null && to != null && to!.isBefore(from!);

  int get activeCount =>
      (from != null || to != null ? 1 : 0) +
      (accountId != null ? 1 : 0) +
      (partyId != null ? 1 : 0) +
      (leaseId != null ? 1 : 0) +
      (journals.isNotEmpty ? 1 : 0) +
      (lettering != Lettering.all ? 1 : 0) +
      (side != null ? 1 : 0) +
      (amountMin != null || amountMax != null ? 1 : 0);

  LineFilters copyWith({
    String? currency,
    DateTime? from,
    DateTime? to,
    bool clearPeriod = false,
    String? accountId,
    bool clearAccount = false,
    String? partyId,
    bool clearParty = false,
    String? leaseId,
    bool clearLease = false,
    Set<String>? journals,
    Lettering? lettering,
    SideFilter? side,
    bool clearSide = false,
    int? amountMin,
    int? amountMax,
    bool replaceAmounts = false,
    String? query,
    SearchField? searchIn,
  }) => LineFilters(
    currency: currency ?? this.currency,
    from: clearPeriod ? null : from ?? this.from,
    to: clearPeriod ? null : to ?? this.to,
    accountId: clearAccount ? null : accountId ?? this.accountId,
    partyId: clearAccount || clearParty ? null : partyId ?? this.partyId,
    leaseId: clearLease ? null : leaseId ?? this.leaseId,
    journals: journals ?? this.journals,
    lettering: lettering ?? this.lettering,
    side: clearSide ? null : side ?? this.side,
    amountMin: replaceAmounts ? amountMin : amountMin ?? this.amountMin,
    amountMax: replaceAmounts ? amountMax : amountMax ?? this.amountMax,
    query: query ?? this.query,
    searchIn: searchIn ?? this.searchIn,
  );

  Map<String, Object?> toQuery({required int page, required int perPage}) {
    final text = query.trim();
    final sortedJournals = journals.toList()..sort();
    return {
      'currency': currency,
      'page': page,
      'per_page': perPage,
      if (from != null) 'from': Formatters.isoDate(from!),
      if (to != null) 'to': Formatters.isoDate(to!),
      'account': ?accountId,
      'party': ?partyId,
      'lease': ?leaseId,
      for (var i = 0; i < sortedJournals.length; i++)
        'journals[$i]': sortedJournals[i],
      if (lettering != Lettering.all) 'lettering': lettering.key,
      if (side != null) 'side': side!.key,
      'amount_min': ?amountMin,
      'amount_max': ?amountMax,
      if (text.isNotEmpty) 'q': text,
      if (text.isNotEmpty && searchIn != SearchField.all) 'in': searchIn.key,
    };
  }
}
