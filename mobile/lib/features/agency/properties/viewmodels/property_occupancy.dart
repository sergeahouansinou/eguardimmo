import '../models/occupancy.dart';
import '../models/unit.dart';
import 'unit_list_viewmodel.dart';

enum OccupationDay() {
  free,
  reserved,
  rented,
}

/// Occupation d'un bien calculée à partir de ses lots actifs : part de lots
/// loués aujourd'hui et état de chacun des trente prochains jours.
class const PropertyOccupancy({
  required final int active,
  required final int occupied,
  required final List<OccupationDay> days,
  required final int photos,
  required final int surfaceHundredths,
  required final int? rooms,
}) {
  static const horizon = 30;

  factory PropertyOccupancy.of(List<UnitRow> rows, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final live = [
      for (final row in rows)
        if (!row.unit.isArchived) row,
    ];
    OccupationDay stateOn(DateTime day) {
      var state = OccupationDay.free;
      for (final row in live) {
        final lease = row.occupancy?.lease;
        if (lease == null || lease.startsOn.isAfter(day)) continue;
        final end = lease.endDate;
        if (end != null && end.isBefore(day)) continue;
        if (lease.phase == OccupancyPhase.upcoming) {
          if (state == OccupationDay.free) state = OccupationDay.reserved;
        } else if (lease.phase != OccupancyPhase.ended &&
            lease.phase != OccupancyPhase.draft) {
          return OccupationDay.rented;
        }
      }
      return state;
    }

    int? rooms;
    for (final row in live) {
      if (row.unit.characteristics['rooms'] case final int count) {
        rooms = (rooms ?? 0) + count;
      }
    }
    return PropertyOccupancy(
      active: live.length,
      occupied: live.where((row) => row.isOccupied).length,
      days: [
        for (var i = 0; i < horizon; i++)
          stateOn(DateTime(today.year, today.month, today.day + i)),
      ],
      photos: live.fold(0, (sum, row) => sum + row.unit.photoCount),
      surfaceHundredths: live.fold(
        0,
        (sum, row) => sum + (row.unit.surfaceHundredths ?? 0),
      ),
      rooms: rooms,
    );
  }

  int get free => active - occupied;
  int get percent => active == 0 ? 0 : (occupied * 100 / active).round();

  String? get heroLabel {
    if (active == 0) return null;
    if (occupied == active) return 'Loué';
    return occupied == 0 ? 'Libre' : 'Partiellement loué';
  }
}

UnitSummary? coverUnit(List<UnitRow> rows) {
  for (final row in rows) {
    if (!row.unit.isArchived && row.unit.coverPhotoId != null) return row.unit;
  }
  return null;
}
