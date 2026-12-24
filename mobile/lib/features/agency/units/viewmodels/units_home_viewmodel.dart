import 'package:flutter/foundation.dart';

import '../../properties/services/units_service.dart';
import '../../properties/viewmodels/unit_list_viewmodel.dart';
import '../../properties/viewmodels/write_guard.dart';
import '../models/unit_row_display.dart';
import '../models/units_filter.dart';

class const UnitActionResult(
  final String message, {
  final bool error = false,
}) {}

class UnitsHomeViewModel(
  final UnitsService _service,
  final String organization, {
  final WriteGuard? guard,
}) extends ChangeNotifier {
  late final WriteGuard _guard = guard ?? WriteGuard();
  UnitsFilter _filter = const UnitsFilter();

  UnitsFilter get filter => _filter;
  bool get busy => _guard.busy;

  void update(UnitsFilter next) {
    _filter = next;
    notifyListeners();
  }

  void reset() => update(UnitsFilter(query: _filter.query));

  Future<UnitActionResult> toggleArchive(UnitRow row, List<UnitRow> all) async {
    final archived = row.unit.isArchived;
    if (!archived && UnitRowDisplay.activeAnnexes(row, all) > 0) {
      return const UnitActionResult(
        'Archivez d’abord les annexes actives de cette unité',
        error: true,
      );
    }
    final outcome = await _guard.run(() async {
      if (archived) {
        await _service.restore(organization, row.unit.id);
      } else {
        await _service.archive(organization, row.unit.id);
      }
    }, onChange: notifyListeners);
    return switch (outcome) {
      WriteSaved() => UnitActionResult(
        archived ? 'Unité restaurée' : 'Unité archivée',
      ),
      WriteRejected(:final message) => UnitActionResult(message, error: true),
      WriteSkipped() => const UnitActionResult(
        'Une action est déjà en cours',
        error: true,
      ),
    };
  }
}

List<({String id, String name})> propertiesOf(List<UnitRow> rows) {
  final seen = <String, String>{};
  for (final row in rows) {
    seen.putIfAbsent(row.unit.propertyId, () => row.unit.propertyName);
  }
  final list = [for (final e in seen.entries) (id: e.key, name: e.value)]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return list;
}
