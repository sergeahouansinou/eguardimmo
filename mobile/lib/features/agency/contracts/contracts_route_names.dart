import '../../../core/routes/app_routes.dart';

/// Contrats fournisseur : fiche et formulaire, ouverts depuis les
/// fournisseurs.
abstract final class ContractRoutes() {
  static const detail = '${RouteName.agencySuppliers}/contrats/detail';
  static const form = '${RouteName.agencySuppliers}/contrats/formulaire';
}

const Map<String, String> contractsParents = {
  ContractRoutes.detail: RouteName.agencySuppliers,
  ContractRoutes.form: RouteName.agencySuppliers,
};
