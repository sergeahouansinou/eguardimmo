import '../../../core/media/media_paths.dart';
import '../../../core/utils/json_reader.dart';

class const AppUser({
  required final String id,
  required final String name,
  required final String email,
  required final DateTime? emailVerifiedAt,
  required final String? phone,
  final String? avatarPath,
  final DateTime? lastLoginAt,
  final DateTime? previousLoginAt,
}) {
  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    email: Json.string(json, 'email'),
    emailVerifiedAt: Json.dateOrNull(json, 'email_verified_at'),
    phone: Json.stringOrNull(json, 'phone'),
    avatarPath: _avatar(Json.stringOrNull(json, 'avatar_url')),
    lastLoginAt: Json.dateOrNull(json, 'last_login_at'),
    previousLoginAt: Json.dateOrNull(json, 'previous_login_at'),
  );

  static String? _avatar(String? url) => url == null || url.isEmpty
      ? null
      : MediaPaths.userAvatar(version: MediaPaths.logoVersionOf(url));

  bool get emailVerified => emailVerifiedAt != null;
}
