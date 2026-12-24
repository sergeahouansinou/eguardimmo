import '../../../../core/routes/route_args.dart';
import 'property_kind.dart';

/// Création : le type choisi à l'écran précédent. Édition : le lot dont on
/// retrouve le site et l'annonce.
class const PropertyWizardArgs({
  final PropertyKind kind = PropertyKind.apartment,
  final String? unitId,
}) {
  bool get isEdit => unitId != null;

  bool get isValid => unitId == null || ResourceArgs(unitId!).isValid;
}

/// Retour de l'assistant : de quoi ouvrir la fiche créée ou modifiée.
class const PropertyWizardResult({
  required final String propertyId,
  final String? unitId,
}) {}
