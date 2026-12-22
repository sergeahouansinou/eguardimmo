import '../../../core/utils/json_reader.dart';

class const TwoFactorStatus({
  required final bool enabled,
  required final DateTime? enabledAt,
  required final int backupCodesRemaining,
  required final int backupCodesTotal,
  required final bool pending,
}) {
  factory TwoFactorStatus.fromJson(Map<String, Object?> json) =>
      TwoFactorStatus(
        enabled: Json.boolean(json, 'enabled'),
        enabledAt: Json.dateOrNull(json, 'enabled_at'),
        backupCodesRemaining: Json.integer(json, 'backup_codes_remaining'),
        backupCodesTotal: Json.integer(json, 'backup_codes_total'),
        pending: json['pending'] == true,
      );
}

class const LinkedAccount({
  required final String provider,
  required final bool linked,
  required final String? email,
}) {
  factory LinkedAccount.fromJson(Map<String, Object?> json) => LinkedAccount(
    provider: Json.string(json, 'provider'),
    linked: Json.boolean(json, 'linked'),
    email: Json.stringOrNull(json, 'email'),
  );

  String get label => switch (provider) {
    'google' => 'Google',
    'apple' => 'Apple',
    _ => provider,
  };
}

class const SecurityOverview({
  required final String email,
  required final bool emailVerified,
  required final bool hasPassword,
  required final TwoFactorStatus twoFactor,
  required final List<LinkedAccount> linkedAccounts,
}) {
  factory SecurityOverview.fromJson(Map<String, Object?> json) =>
      SecurityOverview(
        email: Json.string(json, 'email'),
        emailVerified: Json.boolean(json, 'email_verified'),
        hasPassword: Json.boolean(json, 'has_password'),
        twoFactor: TwoFactorStatus.fromJson(Json.child(json, 'two_factor')),
        linkedAccounts: [
          for (final entry in Json.list(
            json['linked_accounts'],
            'linked_accounts',
          ))
            LinkedAccount.fromJson(Json.object(entry, 'compte lié')),
        ],
      );
}

class const SignInActivity({
  required final int failedAttempts,
  required final DateTime? lastNewDeviceAt,
  required final DateTime? passwordChangedAt,
}) {
  factory SignInActivity.fromJson(Map<String, Object?> json) => SignInActivity(
    failedAttempts: Json.integer(json, 'failed_attempts'),
    lastNewDeviceAt: Json.dateOrNull(json, 'last_new_device_at'),
    passwordChangedAt: Json.dateOrNull(json, 'password_changed_at'),
  );
}

class const SecuritySnapshot({
  required final SecurityOverview overview,
  required final SignInActivity activity,
  final List<MobileDevice> devices = const [],
}) {
  SecuritySnapshot withDevices(List<MobileDevice> value) =>
      SecuritySnapshot(overview: overview, activity: activity, devices: value);
}

class const MobileDevice({
  required final String id,
  required final String name,
  required final DateTime? lastUsedAt,
  required final DateTime? createdAt,
  required final DateTime? expiresAt,
  required final bool current,
}) {
  factory MobileDevice.fromJson(Map<String, Object?> json) => MobileDevice(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'name'),
    lastUsedAt: Json.dateOrNull(json, 'last_used_at'),
    createdAt: Json.dateOrNull(json, 'created_at'),
    expiresAt: Json.dateOrNull(json, 'expires_at'),
    current: Json.boolean(json, 'current'),
  );
}

class const TwoFactorSetup({
  required final String secret,
  required final String otpauthUri,
  required final DateTime expiresAt,
}) {
  factory TwoFactorSetup.fromJson(Map<String, Object?> json) => TwoFactorSetup(
    secret: Json.string(json, 'secret'),
    otpauthUri: Json.string(json, 'otpauth_uri'),
    expiresAt: Json.date(json, 'expires_at'),
  );

  String get groupedSecret => [
    for (var i = 0; i < secret.length; i += 4)
      secret.substring(i, i + 4 > secret.length ? secret.length : i + 4),
  ].join(' ');
}
