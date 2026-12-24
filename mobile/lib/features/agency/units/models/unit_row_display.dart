import '../../../../core/utils/formatters.dart';
import '../../properties/models/unit_characteristics.dart';
import '../../properties/viewmodels/unit_list_viewmodel.dart';

enum UnitMetaIcon() {
  bedroom,
  bathroom,
  surface,
  covered,
  storefront,
  lockable,
}

enum UnitArtKind() {
  house,
  parking,
  cellar,
}

class const UnitMeta(final UnitMetaIcon icon, final String text) {}

abstract final class UnitRowDisplay() {
  static String floorText(int floor) => switch (floor) {
    < 0 => 'Sous-sol',
    0 => 'Rez-de-chaussée',
    _ => 'Étage $floor',
  };

  static String subtitle(UnitRow row) => [
    row.unit.propertyName,
    if (row.unit.floor case final floor?) floorText(floor),
  ].join(' · ');

  static List<UnitMeta> meta(UnitRow row) {
    final unit = row.unit;
    final values = unit.characteristics;
    final surface = unit.surfaceHundredths;
    final area = surface == null
        ? null
        : UnitMeta(UnitMetaIcon.surface, Formatters.surface(surface));
    bool flag(String key) => values[key] == true;
    return switch (unit.type.sense) {
      UnitSense.residential => [
        if (values['bedrooms'] case final int rooms)
          UnitMeta(UnitMetaIcon.bedroom, '$rooms ch.'),
        if (values['bathrooms'] case final int baths)
          UnitMeta(UnitMetaIcon.bathroom, '$baths sdb'),
        ?area,
      ],
      UnitSense.parking => [
        ?area,
        if (flag('covered')) const UnitMeta(UnitMetaIcon.covered, 'Couvert'),
      ],
      UnitSense.commercial => [
        ?area,
        if (flag('has_storefront'))
          const UnitMeta(UnitMetaIcon.storefront, 'Vitrine'),
      ],
      UnitSense.storage => [
        ?area,
        if (flag('lockable'))
          const UnitMeta(UnitMetaIcon.lockable, 'Verrouillable'),
      ],
      UnitSense.land || null => [?area],
    };
  }

  static UnitArtKind artKind(UnitRow row) => switch (row.unit.type.sense) {
    UnitSense.parking => UnitArtKind.parking,
    UnitSense.storage => UnitArtKind.cellar,
    _ => UnitArtKind.house,
  };

  static bool canLease(UnitRow row) =>
      !row.unit.isArchived &&
      row.occupancy != null &&
      !row.isOccupied &&
      row.unit.type.sense != UnitSense.land;

  static String? parentReference(UnitRow row, List<UnitRow> all) {
    final parent = row.unit.parentUnitId;
    if (parent == null) return null;
    for (final other in all) {
      if (other.unit.id == parent) return other.unit.reference;
    }
    return null;
  }

  static int activeAnnexes(UnitRow row, List<UnitRow> all) => all
      .where(
        (other) =>
            other.unit.parentUnitId == row.unit.id && !other.unit.isArchived,
      )
      .length;
}
