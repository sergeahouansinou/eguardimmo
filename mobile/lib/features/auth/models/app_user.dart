import '../../../core/utils/json_reader.dart';

class const AppUser({
  required final String id,
  required final String name,
  required final String email,
  required final DateTime? emailVerifiedAt,
  required final String? phone,
  final String? avatarPath,
}) {
  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    email: Json.string(json, 'email'),
    emailVerifiedAt: Json.dateOrNull(json, 'email_verified_at'),
    phone: Json.stringOrNull(json, 'phone'),
    avatarPath: Json.stringOrNull(json, 'avatar_url'),
  );

  bool get emailVerified => emailVerifiedAt != null;
}
