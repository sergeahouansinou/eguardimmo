import 'team_enums.dart';

class const InviteCommand({
  required final String email,
  required final String firstName,
  required final String lastName,
  required final MemberRole role,
  final String? message,
}) {
  Map<String, Object?> toJson() => {
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'role': role.wire,
    'scope': {'type': 'all'},
    if (message != null) 'message': message,
  };
}

class const ProfileCommand({
  required final String firstName,
  required final String lastName,
  final Civility? civility,
  final String? jobTitle,
}) {
  Map<String, Object?> toJson() => {
    'first_name': firstName,
    'last_name': lastName,
    'civility': civility?.wire,
    'job_title': jobTitle,
  };
}
