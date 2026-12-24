import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/reauth/reauth_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../../auth/models/app_user.dart';
import '../models/security_overview.dart';

class const AccountService(final ApiClient _api) {
  static const avatarMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  Future<AppUser> updateName(String name) async =>
      _user(await _api.patch('/me', body: {'name': name}));

  Future<AppUser> updatePhone(String? phone) async =>
      _user(await _api.put('/me/phone', body: {'phone': phone}));

  Future<int> requestEmailChange(String email) async => Json.integer(
    Json.data(
      await _api.post('/me/email-change', body: {'email': email}),
      'changement d’adresse',
    ),
    'expires_in_minutes',
  );

  Future<void> cancelEmailChange() => _api.delete('/me/email-change');

  Future<AppUser> confirmEmailChange(String code) async => _user(
    await _api.post('/me/email-change/confirmation', body: {'code': code}),
  );

  Future<AppUser> uploadAvatar(
    Uint8List bytes, {
    required String mimeType,
  }) async => _user(
    await _api.post(
      '/me/avatar',
      body: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'avatar.${_extension(mimeType)}',
          contentType: DioMediaType.parse(mimeType),
        ),
      }),
    ),
  );

  Future<AppUser> removeAvatar() async =>
      _user(await _api.delete('/me/avatar'));

  Future<SecuritySnapshot> security() async {
    final results = await Future.wait<Object?>([
      _api.get('/me/security'),
      _api.get('/me/sign-in-activity'),
      devices(),
    ]);
    return SecuritySnapshot(
      overview: SecurityOverview.fromJson(Json.data(results[0], 'sécurité')),
      activity: SignInActivity.fromJson(Json.data(results[1], 'activité')),
      devices: results[2]! as List<MobileDevice>,
    );
  }

  Future<SecurityOverview> overview() async => SecurityOverview.fromJson(
    Json.data(await _api.get('/me/security'), 'sécurité'),
  );

  Future<List<MobileDevice>> devices() async => [
    for (final entry in Json.dataList(
      await _api.get('/me/devices'),
      'appareils',
    ))
      MobileDevice.fromJson(Json.object(entry, 'appareil')),
  ];

  Future<void> revokeDevice(String id) =>
      _api.delete('/me/devices/${PathIds.uuid(id)}');

  Future<int> revokeOtherDevices() async => Json.integer(
    Json.data(await _api.delete('/me/devices'), 'appareils révoqués'),
    'revoked',
  );

  Future<void> prove(ReauthMethod method, String value) =>
      ReauthService(api: _api).prove(method, value);

  Future<void> changePassword({
    required String? current,
    required String password,
    required String confirmation,
  }) async {
    await _api.put(
      '/me/password',
      body: {
        'current_password': ?current,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
  }

  Future<TwoFactorSetup> startTwoFactor() async => TwoFactorSetup.fromJson(
    Json.data(await _api.post('/me/two-factor'), 'double authentification'),
  );

  Future<List<String>> confirmTwoFactor(String code) async => _codes(
    await _api.post('/me/two-factor/confirmation', body: {'code': code}),
  );

  Future<void> disableTwoFactor() => _api.delete('/me/two-factor');

  Future<List<String>> regenerateRecoveryCodes() async =>
      _codes(await _api.post('/me/two-factor/recovery-codes'));

  Future<void> deleteAccount() => _api.delete('/me');

  static AppUser _user(Object? body) =>
      AppUser.fromJson(Json.data(body, 'compte'));

  static List<String> _codes(Object? body) =>
      Json.strings(Json.data(body, 'codes de secours'), 'recovery_codes');

  static String _extension(String mimeType) => switch (mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
}
