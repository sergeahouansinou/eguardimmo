import 'supplier_party.dart';
import 'supplier_profile.dart';
import 'trade_term.dart';

/// Fiche d'un prestataire : profil, métiers et coordonnées de l'annuaire.
/// Les coordonnées sont lues à part : si leur lecture échoue, [contactError]
/// le dit et le reste de la fiche s'affiche.
class const SupplierDetail({
  required final SupplierProfile profile,
  required final List<TradeTerm> terms,
  final SupplierContact? contact,
  final String? contactError,
}) {
  SupplierDetail withProfile(SupplierProfile next) => SupplierDetail(
    profile: next,
    terms: terms,
    contact: contact,
    contactError: contactError,
  );

  String get tradeText => tradeLabels(profile.tradeTermIds, terms);
}
