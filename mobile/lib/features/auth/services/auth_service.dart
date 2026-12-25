import '../../../core/services/api_client.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/token_storage.dart';
import '../../../core/utils/json_reader.dart';
import '../models/app_user.dart';
import '../models/login_result.dart';
import '../models/registration_profile.dart';
import '../models/social_credential.dart';

class const AuthService(
  final ApiClient _api,
  final TokenStorage _tokens, {
  required final String deviceName,
}) {
  Future<LoginResult> login({
    required String email,
    required String password,
  }) async => LoginResult.fromBody(
    await _api.post(
      '/auth/token',
      authenticated: false,
      body: {'email': email, 'password': password, 'device_name': deviceName},
    ),
  );

  Future<LoginResult> completeTwoFactor({
    required String challenge,
    String? code,
    String? recoveryCode,
    String? emailCode,
  }) async => LoginResult.fromBody(
    await _api.post(
      '/auth/token/two-factor',
      authenticated: false,
      body: {
        'challenge': challenge,
        'code': ?code,
        'recovery_code': ?recoveryCode,
        'email_code': ?emailCode,
      },
    ),
  );

  Future<EmailCodeDelivery> requestEmailCode(String challenge) async =>
      EmailCodeDelivery.fromBody(
        await _api.post(
          '/auth/token/two-factor/email',
          authenticated: false,
          body: {'challenge': challenge},
        ),
      );

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required RegistrationProfile profile,
  }) async {
    await _api.post(
      '/auth/mobile/register',
      authenticated: false,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        'intended_profile': profile.apiValue,
      },
    );
  }

  Future<void> resendVerification(String email) async {
    await _api.post(
      '/auth/email/verification-notification',
      authenticated: false,
      body: {'email': email},
    );
  }

  Future<void> requestPasswordReset(String email) async {
    await _api.post(
      '/auth/mobile/password-reset',
      authenticated: false,
      body: {'email': email},
    );
  }

  Future<bool> isPasswordResetLinkValid({
    required String email,
    required String token,
  }) async {
    final data = Json.data(
      await _api.post(
        '/auth/password-reset/status',
        authenticated: false,
        body: {'email': email, 'token': token},
      ),
      'état du lien',
    );
    return Json.string(data, 'status') == 'valid';
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String token,
    required String password,
  }) async {
    await _api.post(
      '/auth/mobile/password-reset/confirm',
      authenticated: false,
      body: {
        'email': email,
        'token': token,
        'password': password,
        'password_confirmation': password,
      },
    );
  }

  Future<LoginResult> loginWithSocial({
    required SocialProvider provider,
    required SocialCredential credential,
    RegistrationProfile? registerAs,
  }) async => LoginResult.fromBody(
    await _api.post(
      '/auth/social/${provider.name}/token',
      authenticated: false,
      body: {
        'id_token': credential.idToken,
        'nonce': credential.nonce,
        'authorization_code': ?credential.authorizationCode,
        'device_name': deviceName,
        'intent': registerAs == null ? 'login' : 'register',
        'profile': ?registerAs?.apiValue,
        'name': ?credential.fullName,
      },
    ),
  );

  Future<AppUser> fetchMe() async =>
      AppUser.fromJson(Json.data(await _api.get('/me'), '/me'));

  Future<String?> storedToken() => _tokens.read();

  Future<void> saveToken(String token) => _tokens.write(token);

  Future<void> forgetToken() => _tokens.clear();

  /// Révoque le jeton courant côté serveur (`DELETE /auth/token`, 204), puis
  /// l'efface du stockage sécurisé. Renvoie false si la révocation n'a pas pu
  /// être confirmée : le jeton local est effacé dans tous les cas.
  Future<bool> revokeAndForget() async {
    var revoked = true;
    try {
      await _api.delete('/auth/token');
    } on ApiException catch (error) {
      revoked = error.isUnauthorized;
    }
    await _tokens.clear();
    return revoked;
  }
}
