import '../../../../core/display/list_display_options.dart';
import '../../ui/ag_registry.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'occupancy.dart';

/// Statut d'un lot dans la liste du bien, déduit de son occupation.
enum LotUnitStatus(final String label, final AgTone tone) {
  occupied('Occupé', AgTone.ok),
  available('Disponible', AgTone.info),
  upcoming('Bail à venir', AgTone.warning),
  notice('Préavis', AgTone.error),
  archived('Archivé', AgTone.neutral);

  static LotUnitStatus? of(UnitRow row) {
    if (row.unit.isArchived) return archived;
    final occupancy = row.occupancy;
    if (occupancy == null) return null;
    return switch (occupancy.lease?.phase) {
      OccupancyPhase.notice => notice,
      OccupancyPhase.upcoming => upcoming,
      _ when !occupancy.vacant => occupied,
      _ => available,
    };
  }

  bool get isLive => this == occupied || this == notice;
}

enum LotUnitsScope(final String label) {
  all('Tous'),
  occupied('Occupés'),
  available('Disponibles'),
  archived('Archivés');

  bool matches(UnitRow row, String query) {
    final status = LotUnitStatus.of(row);
    final archived = row.unit.isArchived;
    final scoped = switch (this) {
      LotUnitsScope.all => !archived,
      LotUnitsScope.occupied => status?.isLive ?? false,
      LotUnitsScope.available => status == LotUnitStatus.available,
      LotUnitsScope.archived => archived,
    };
    final term = ListDisplaySpec.fold(query.trim());
    return scoped &&
        (term.isEmpty ||
            ListDisplaySpec.fold('${row.unit.reference} ${row.unit.type.label}')
                .contains(term));
  }
}
