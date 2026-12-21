import 'supplier_profile.dart';
import 'trade_term.dart';

/// Un prestataire de l'annuaire avec ses métiers déjà résolus en libellés.
class const SupplierRow({
  required final SupplierProfile profile,
  required final String tradeLabel,
  required final List<String> tradeIds,
}) {
  String get name => profile.name;
}

/// Prestataires lus (filtrés par statut côté serveur) et métiers du
/// catalogue. Recherche et filtre par métier se font ici, côté client : le
/// serveur ne filtre que par statut.
class const SupplierDirectory({
  required final List<SupplierProfile> profiles,
  required final List<TradeTerm> terms,
}) {
  List<SupplierRow> rows({String? tradeId}) => [
    for (final profile in profiles)
      if (tradeId == null || profile.tradeTermIds.contains(tradeId))
        SupplierRow(
          profile: profile,
          tradeLabel: tradeLabels(profile.tradeTermIds, terms),
          tradeIds: profile.tradeTermIds,
        ),
  ];

  List<TradeTerm> get usedTrades {
    final used = {for (final profile in profiles) ...profile.tradeTermIds};
    return [
      for (final term in terms)
        if (used.contains(term.id)) term,
    ];
  }
}
