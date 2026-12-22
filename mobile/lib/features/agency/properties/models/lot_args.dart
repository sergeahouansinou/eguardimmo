import '../../../../core/routes/route_args.dart';

/// Argument de l'écran des photos d'un lot : le lot et, pour le titre, sa
/// référence déjà connue de la liste appelante.
class const UnitImagesArgs(final String unitId, {final String? reference}) {
  bool get isValid => ResourceArgs(unitId).isValid;
}

/// Argument de la feuille de gestion d'annonce : l'annonce connue, ou le lot
/// dont on retrouve l'annonce, et le bien concerné par la zone critique. Un
/// bien seul ouvre l'annonce de son lot unique ou propose le choix du lot.
class const ListingActionsArgs({
  final String? listingId,
  final String? unitId,
  final String? propertyId,
  final String? propertyName,
}) {
  bool get isValid =>
      (listingId != null || unitId != null || propertyId != null) &&
      (listingId == null || ResourceArgs(listingId!).isValid) &&
      (unitId == null || ResourceArgs(unitId!).isValid) &&
      (propertyId == null || ResourceArgs(propertyId!).isValid);
}
