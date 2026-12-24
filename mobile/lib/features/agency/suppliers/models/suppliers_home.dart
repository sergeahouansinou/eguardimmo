import '../../../../core/models/money.dart';
import '../../contracts/models/supplier_contract.dart';
import 'supplier_profile.dart';
import 'trade_term.dart';

enum SuppliersTab(final String label) {
  suppliers('Fournisseurs'),
  contracts('Contrats'),
  stats('Stats'),
}

enum SupplierFilter(final String label, final SupplierStatus? status) {
  all('Tous', null),
  active('Actifs', SupplierStatus.active),
  suspended('Suspendus', SupplierStatus.suspended),
  archived('Archivés', SupplierStatus.archived),
}

enum ContractFilter(final String label, final ContractStatus? status) {
  all('Tous', null),
  active('Actifs', ContractStatus.active),
  draft('Brouillons', ContractStatus.draft),
  expired('Expirés', ContractStatus.expired),
  terminated('Résiliés', ContractStatus.terminated),
  renewed('Renouvelés', ContractStatus.renewed),
}

/// Fournisseurs, contrats et métiers de l'agence, lus en entier : filtre de
/// statut, recherche et chiffres de l'onglet Stats se font sur cette copie.
class const SuppliersHome({
  required final List<SupplierProfile> suppliers,
  required final List<SupplierContract> contracts,
  required final List<TradeTerm> terms,
}) {
  String trades(SupplierProfile supplier) =>
      tradeLabels(supplier.tradeTermIds, terms);

  String? firstTrade(SupplierProfile supplier) {
    for (final id in supplier.tradeTermIds) {
      final term = terms.where((term) => term.id == id).firstOrNull;
      if (term != null) return term.label;
    }
    return null;
  }

  List<SupplierProfile> visibleSuppliers(SupplierFilter filter, String query) {
    final needle = query.trim().toLowerCase();
    return [
      for (final supplier in suppliers)
        if ((filter.status == null || supplier.status == filter.status) &&
            (needle.isEmpty ||
                [
                  supplier.name,
                  trades(supplier),
                  supplier.contact?.headline ?? '',
                  supplier.contact?.phone ?? '',
                  supplier.contact?.email ?? '',
                ].any((text) => text.toLowerCase().contains(needle))))
          supplier,
    ];
  }

  List<SupplierContract> visibleContracts(ContractFilter filter, String query) {
    final needle = query.trim().toLowerCase();
    return [
      for (final contract in contracts)
        if ((filter.status == null || contract.status == filter.status) &&
            (needle.isEmpty ||
                [
                  contract.title,
                  contract.reference,
                  contract.supplier.label,
                ].any((text) => text.toLowerCase().contains(needle))))
          contract,
    ];
  }

  int get activeSuppliers =>
      suppliers.where((s) => s.status == SupplierStatus.active).length;

  int get preferredSuppliers => suppliers.where((s) => s.preferred).length;

  List<SupplierContract> get activeContracts =>
      contracts.where((contract) => contract.isActive).toList();

  int get expiringSoon =>
      activeContracts.where((contract) => contract.expiresSoon).length;

  /// Somme des montants des contrats actifs ; null si les devises diffèrent.
  Money? get activeTotal {
    final active = activeContracts;
    if (active.isEmpty) return null;
    final currencies = active.map((c) => c.amount.currency).toSet();
    if (currencies.length != 1) return null;
    return active.map((c) => c.amount).reduce((a, b) => a + b);
  }
}
