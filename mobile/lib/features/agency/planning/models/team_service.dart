import '../../../../core/utils/json_reader.dart';
import 'team_enums.dart';
import 'team_person.dart';

class const TeamService({
  required final String id,
  required final String reference,
  required final String name,
  required final ServiceType type,
  required final ServiceStatus status,
  required final String startTime,
  required final String endTime,
  required final String color,
  required final List<int> recurrenceDays,
  required final int assignmentsCount,
  required final TeamPerson createdBy,
  final String? description,
  final DateTime? publishedAt,
  final DateTime? createdAt,
}) {
  factory TeamService.fromJson(Map<String, Object?> json) => TeamService(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    name: Json.string(json, 'name'),
    type: ServiceType.parse(Json.string(json, 'type')),
    status: ServiceStatus.parse(Json.string(json, 'status')),
    startTime: Json.string(json, 'start_time'),
    endTime: Json.string(json, 'end_time'),
    color: Json.string(json, 'color'),
    recurrenceDays: [
      for (final day in Json.list(json['recurrence_days'], 'recurrence_days'))
        if (day is int && day >= 1 && day <= 7)
          day
        else
          throw const FormatException('« recurrence_days » : jour 1 à 7'),
    ],
    description: Json.stringOrNull(json, 'description'),
    assignmentsCount: Json.integer(json, 'assignments_count'),
    createdBy: TeamPerson.fromJson(Json.child(json, 'created_by')),
    publishedAt: Json.dateOrNull(json, 'published_at'),
    createdAt: Json.dateOrNull(json, 'created_at'),
  );

  bool get isRecurring => recurrenceDays.isNotEmpty;

  /// « Lun – Ven », « Tous les jours », « Ponctuel » ou la liste des jours.
  String get recurrenceLabel {
    const names = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    if (recurrenceDays.isEmpty) return 'Ponctuel';
    if (recurrenceDays.length == 7) return 'Tous les jours';
    final days = [...recurrenceDays]..sort();
    final contiguous = days.last - days.first == days.length - 1;
    if (days.length == 1) return names[days.first - 1];
    return contiguous
        ? '${names[days.first - 1]} – ${names[days.last - 1]}'
        : days.map((day) => names[day - 1]).join(', ');
  }

  String get hours => '$startTime - $endTime';

  bool get isDraft => status == ServiceStatus.draft;

  bool get isPublished => status == ServiceStatus.published;
}

/// Brouillon d'un nouveau service : le serveur donne la couleur du type, la
/// référence et le statut « Brouillon ».
class const ServiceDraft({
  required final String name,
  required final ServiceType type,
  required final String startTime,
  required final String endTime,
}) {
  Map<String, Object?> toJson() => {
    'name': name,
    'type': type.key,
    'start_time': startTime,
    'end_time': endTime,
  };

  String get fingerprint => toJson().toString();
}
