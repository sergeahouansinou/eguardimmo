import '../../contracts/models/supplier_contract.dart';
import '../../models/agency_intervention.dart';
import 'supplier_invoice.dart';
import 'supplier_party.dart';
import 'supplier_profile.dart';
import 'trade_term.dart';

/// Lecture secondaire d'une fiche : le contenu, ou le message de l'échec. Une
/// section illisible ne masque jamais le reste de la fiche.
class const SupplierSection<T>({final T? data, final String? error}) {}

/// Fiche d'un prestataire : profil, métiers, identité de l'annuaire (SIRET) et
/// activité (interventions, factures, contrats).
class const SupplierDetail({
  required final SupplierProfile profile,
  required final List<TradeTerm> terms,
  required final SupplierSection<SupplierContact> contact,
  required final SupplierSection<List<AgencyIntervention>> interventions,
  required final SupplierSection<SupplierInvoices> invoices,
  required final SupplierSection<List<SupplierContract>> contracts,
}) {
  SupplierDetail withProfile(SupplierProfile next) => SupplierDetail(
    profile: next,
    terms: terms,
    contact: contact,
    interventions: interventions,
    invoices: invoices,
    contracts: contracts,
  );

  List<String> get tradeNames => [
    for (final id in profile.tradeTermIds)
      terms.where((term) => term.id == id).firstOrNull?.label ??
          TradeTerm.inactiveLabel,
  ];
}
