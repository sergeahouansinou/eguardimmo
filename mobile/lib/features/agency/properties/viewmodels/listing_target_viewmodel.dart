import '../../../../core/state/async_view_model.dart';
import '../../visits/listings/models/listing.dart';
import '../../visits/listings/services/listings_service.dart';
import '../models/unit.dart';
import '../services/units_service.dart';

/// Lot visé par la feuille d'annonce, son annonce non archivée (s'il en a une)
/// et, quand un bien compte plusieurs lots actifs, les lots à choisir.
class const ListingTarget({
  final String? unitId,
  final Listing? listing,
  final List<UnitSummary> choices = const [],
}) {}

class ListingTargetViewModel(
  final UnitsService _units,
  final ListingsService _listings,
  final String organization, {
  final String? unitId,
  final String? propertyId,
  super.logger,
}) extends AsyncViewModel<ListingTarget> {
  @override
  Future<ListingTarget> fetch() async {
    var target = unitId;
    var choices = const <UnitSummary>[];
    if (target == null && propertyId != null) {
      final page = await _units.units(organization, propertyId: propertyId);
      final active = [
        for (final unit in page.items)
          if (!unit.isArchived) unit,
      ];
      if (active.length == 1) {
        target = active.single.id;
      } else {
        choices = active;
      }
    }
    return ListingTarget(
      unitId: target,
      listing: target == null
          ? null
          : await _listings.listingForUnit(organization, target),
      choices: choices,
    );
  }
}
