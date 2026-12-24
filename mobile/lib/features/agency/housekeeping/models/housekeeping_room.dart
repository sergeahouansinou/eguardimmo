import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import 'housekeeping_enums.dart';

class const CleaningRoom({
  required final String unitId,
  required final String name,
  required final String propertyName,
  required final RoomCondition condition,
  final String? note,
  final DateTime? lastCleanedAt,
}) {
  factory CleaningRoom.fromJson(Map<String, Object?> json) => CleaningRoom(
    unitId: Json.string(json, 'unit_id'),
    name: Json.string(json, 'reference'),
    propertyName: Json.string(Json.child(json, 'property'), 'name'),
    condition: RoomCondition.parse(Json.string(json, 'condition')),
    note: Json.stringOrNull(json, 'note'),
    lastCleanedAt: Json.dateOrNull(json, 'last_cleaned_at'),
  );

  String? get subtitle {
    final cleaned = lastCleanedAt;
    if (note != null) return note;
    if (cleaned == null) return null;
    return 'Nettoyé : ${DateFormat('dd/MM HH:mm', Formatters.locale).format(cleaned.toLocal())}';
  }
}

class const CleaningStats({
  required final DateTime date,
  required final Map<CleaningStatus, int> byStatus,
  required final Map<CleaningType, int> byType,
  required final int total,
  required final int done,
  required final int completionRate,
  required final int doneVersusPreviousDay,
  final int? averageDurationMinutes,
}) {
  factory CleaningStats.fromJson(Map<String, Object?> json) {
    final status = Json.child(json, 'by_status');
    final type = Json.child(json, 'by_type');
    return CleaningStats(
      date: Json.day(json, 'date'),
      byStatus: {
        for (final value in CleaningStatus.values)
          value: Json.integer(status, value.key),
      },
      byType: {
        for (final value in CleaningType.values)
          value: Json.integer(type, value.key),
      },
      total: Json.integer(json, 'total'),
      done: Json.integer(json, 'done'),
      completionRate: Json.integer(json, 'completion_rate'),
      doneVersusPreviousDay: Json.integer(json, 'done_versus_previous_day'),
      averageDurationMinutes: Json.integerOrNull(
        json,
        'average_duration_minutes',
      ),
    );
  }

  int countOf(CleaningStatus status) => byStatus[status] ?? 0;

  int get maxTypeCount =>
      byType.values.fold(0, (best, value) => value > best ? value : best);
}
