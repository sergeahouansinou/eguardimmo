import '../../../../core/utils/json_reader.dart';

class const NamedRef({required final String id, required final String name}) {
  factory NamedRef.fromJson(Map<String, Object?> json) =>
      NamedRef(id: Json.string(json, 'id'), name: Json.string(json, 'name'));

  static List<NamedRef> list(Map<String, Object?> json, String key) => [
    for (final entry in Json.list(json[key], key))
      NamedRef.fromJson(Json.object(entry, key)),
  ];
}

class const EventAttendee({
  final String? userId,
  final String? partyId,
  final String? name,
}) {
  factory EventAttendee.fromJson(Map<String, Object?> json) => EventAttendee(
    userId: Json.stringOrNull(json, 'user_id'),
    partyId: Json.stringOrNull(json, 'party_id'),
    name: Json.stringOrNull(json, 'name'),
  );

  String get key => userId ?? partyId ?? '';

  Map<String, Object?> toJson() => {
    if (userId case final id?) 'user_id': id else 'party_id': partyId,
  };

  @override
  bool operator ==(Object other) =>
      other is EventAttendee &&
      other.userId == userId &&
      other.partyId == partyId;

  @override
  int get hashCode => Object.hash(userId, partyId);
}

String? timeOrNull(Map<String, Object?> json, String key) {
  final value = Json.stringOrNull(json, key);
  if (value != null && !RegExp(r'^\d{2}:\d{2}$').hasMatch(value)) {
    throw FormatException('« $key » : heure HH:MM attendue');
  }
  return value;
}
