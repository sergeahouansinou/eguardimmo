import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/occupancy.dart';
import '../models/unit.dart';
import '../services/units_service.dart';

class const UnitRow({
  required final UnitSummary unit,
  final Occupancy? occupancy,
}) {
  bool get isOccupied => occupancy != null && !occupancy!.vacant;
}

class const UnitCover({
  required final String unitId,
  required final String photoId,
}) {}

class const UnitList({
  required final List<UnitRow> rows,
  required final Map<String, UnitCover> covers,
  required final bool truncated,
  final String? occupancyNotice,
}) {
  factory UnitList.of(
    List<UnitRow> rows, {
    bool truncated = false,
    String? occupancyNotice,
  }) {
    final covers = <String, UnitCover>{};
    for (final archived in [false, true]) {
      for (final row in rows) {
        final unit = row.unit;
        final photo = unit.coverPhotoId;
        if (photo != null && unit.isArchived == archived) {
          covers.putIfAbsent(
            unit.propertyId,
            () => UnitCover(unitId: unit.id, photoId: photo),
          );
        }
      }
    }
    return UnitList(
      rows: rows,
      covers: covers,
      truncated: truncated,
      occupancyNotice: occupancyNotice,
    );
  }
}

class UnitListViewModel(
  final UnitsService _service,
  final String organization, {
  final String? propertyId,
  super.logger,
}) extends AsyncViewModel<UnitList> {
  @override
  Future<UnitList> fetch() async {
    final listing = await _service.units(organization, propertyId: propertyId);
    final active = [
      for (final unit in listing.items)
        if (!unit.isArchived) unit.id,
    ];
    final byUnit = <String, Occupancy>{};
    String? notice;
    try {
      for (final entry in await _service.occupancy(organization, active)) {
        byUnit[entry.unitId] = entry;
      }
    } on ApiException catch (error) {
      notice = 'Occupation indisponible : ${ApiErrorText.of(error)}';
    }
    return UnitList.of(
      [
        for (final unit in listing.items)
          UnitRow(unit: unit, occupancy: byUnit[unit.id]),
      ],
      truncated: listing.truncated,
      occupancyNotice: notice,
    );
  }
}
