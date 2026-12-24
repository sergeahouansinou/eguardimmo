import '../../../../core/utils/initials.dart';
import '../../../../core/utils/json_reader.dart';

/// Un membre désigné par son compte ; sans nom, c'est un ancien membre.
class const TeamPerson({
  required final String userId,
  required final bool active,
  final String? name,
}) {
  factory TeamPerson.fromJson(Map<String, Object?> json) => TeamPerson(
    userId: Json.string(json, 'user_id'),
    name: Json.stringOrNull(json, 'name'),
    active: Json.boolean(json, 'active'),
  );

  String get label => name ?? 'Ancien membre';

  String get initials => name == null ? '?' : initialsOf(name!);
}
