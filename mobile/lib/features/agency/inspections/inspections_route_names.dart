import '../../../core/routes/app_routes.dart';
import 'models/inspection.dart';

/// Écrans des états des lieux au-dessus des trois noms déjà déclarés dans
/// `RouteName` (liste d'entrée, fiche, création).
abstract final class InspectionRoutes() {
  static const exits = '${RouteName.agencyInspections}/sorties';
  static const report = '${RouteName.agencyInspection}/rapport';
  static const element = '${RouteName.agencyInspection}/element';
  static const signature = '${RouteName.agencyInspection}/signature';
  static const config = '${RouteName.agencyInspections}/configuration';
}

/// Parents de navigation des écrans ajoutés (à fusionner dans le routeur).
const Map<String, String> inspectionsParents = {
  InspectionRoutes.exits: RouteName.agencyHome,
  InspectionRoutes.report: RouteName.agencyInspections,
  InspectionRoutes.element: RouteName.agencyInspections,
  InspectionRoutes.signature: RouteName.agencyInspections,
  InspectionRoutes.config: RouteName.agencyInspections,
};

/// Argument de la création : type préchoisi (liste de sorties) et bail
/// éventuel (fiche d'un bail).
class const InspectionFormArgs({
  final InspectionKind kind = InspectionKind.entry,
  final String? leaseId,
}) {
  @override
  bool operator ==(Object other) =>
      other is InspectionFormArgs &&
      other.kind == kind &&
      other.leaseId == leaseId;

  @override
  int get hashCode => Object.hash(kind, leaseId);
}
