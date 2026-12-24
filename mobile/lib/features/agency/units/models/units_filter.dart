import '../../../../core/display/list_display_options.dart';
import '../../properties/models/unit_characteristics.dart';
import '../../properties/viewmodels/unit_list_viewmodel.dart';

enum UnitCategory(final String label, final UnitSense? sense) {
  all('Toutes', null),
  housing('Logements', UnitSense.residential),
  parking('Parkings', UnitSense.parking),
  commerce('Commerces', UnitSense.commercial),
  storage('Stockage', UnitSense.storage),
  land('Terrains', UnitSense.land),
}

enum UnitStatusFilter(final String label) {
  active('Actives'),
  archived('Archivées'),
  all('Toutes'),
}

class const UnitsFilter({
  final String query = '',
  final UnitCategory category = UnitCategory.all,
  final UnitStatusFilter status = UnitStatusFilter.active,
  final String? propertyId,
}) {
  UnitsFilter copyWith({
    String? query,
    UnitCategory? category,
    UnitStatusFilter? status,
    String? propertyId,
    bool clearProperty = false,
  }) => UnitsFilter(
    query: query ?? this.query,
    category: category ?? this.category,
    status: status ?? this.status,
    propertyId: clearProperty ? null : propertyId ?? this.propertyId,
  );

  bool get isDefault =>
      status == UnitStatusFilter.active &&
      propertyId == null &&
      category == UnitCategory.all;

  bool matches(UnitRow row) {
    final unit = row.unit;
    final statusOk = switch (status) {
      UnitStatusFilter.all => true,
      UnitStatusFilter.archived => unit.isArchived,
      UnitStatusFilter.active => !unit.isArchived,
    };
    final categoryOk =
        category.sense == null || unit.type.sense == category.sense;
    final propertyOk = propertyId == null || unit.propertyId == propertyId;
    final term = ListDisplaySpec.fold(query.trim());
    final queryOk =
        term.isEmpty ||
        ListDisplaySpec.fold(
          '${unit.reference} ${unit.type.label} ${unit.propertyName}',
        ).contains(term);
    return statusOk && categoryOk && propertyOk && queryOk;
  }

  List<UnitRow> apply(List<UnitRow> rows) => [
    for (final row in rows)
      if (matches(row)) row,
  ];
}
