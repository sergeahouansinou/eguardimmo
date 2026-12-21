import '../../../../../core/utils/json_reader.dart';

class const PartyRef(final String id, final String? name) {
  factory PartyRef.fromJson(Map<String, Object?> json) =>
      PartyRef(Json.string(json, 'id'), Json.stringOrNull(json, 'name'));

  static PartyRef? read(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : PartyRef.fromJson(child);
  }

  String get displayName => name ?? 'Tiers sans nom';

  @override
  bool operator ==(Object other) =>
      other is PartyRef && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

class const MatchRef(final String id, final String code) {
  factory MatchRef.fromJson(Map<String, Object?> json) =>
      MatchRef(Json.string(json, 'id'), Json.string(json, 'code'));

  static MatchRef? read(Map<String, Object?> json, String key) {
    final child = Json.childOrNull(json, key);
    return child == null ? null : MatchRef.fromJson(child);
  }

  @override
  bool operator ==(Object other) =>
      other is MatchRef && other.id == id && other.code == code;

  @override
  int get hashCode => Object.hash(id, code);
}

class const AccountRef({
  required final String id,
  required final String code,
  required final String label,
  required final String role,
}) {
  factory AccountRef.fromJson(Map<String, Object?> json) => AccountRef(
    id: Json.string(json, 'id'),
    code: Json.string(json, 'code'),
    label: Json.string(json, 'label'),
    role: Json.string(json, 'role'),
  );

  String get title => '$code · $label';
}
