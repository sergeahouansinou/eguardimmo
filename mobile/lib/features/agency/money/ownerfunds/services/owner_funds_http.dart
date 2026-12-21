import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/path_ids.dart';

/// Accès HTTP aux fonds de tiers : chemin `/org/{organisation}/…`, en-tête
/// `Idempotency-Key` et message clair quand la double authentification du
/// compte manque (le serveur refuse alors toute action sensible).
abstract final class OwnerFundsHttp() {
  static const twoFactorCode = 'two_factor_required';
  static const twoFactorMessage =
      'Cette action exige la double authentification. Activez-la dans '
      'Compte > Sécurité, puis reconnectez-vous.';

  static String path(String organization, String tail) =>
      '/org/${PathIds.segment(organization)}$tail';

  static String funds(String organization, String tail) =>
      path(organization, '/owner-funds$tail');

  static Future<Object?> get(
    ApiClient api,
    String organization,
    String tail, {
    Map<String, Object?>? query,
  }) => _clear(() => api.get(path(organization, tail), query: query));

  static Future<Object?> post(
    ApiClient api,
    String organization,
    String tail, {
    Object? body,
    String? key,
  }) => _clear(
    () => api.post(
      path(organization, tail),
      body: body ?? const <String, Object?>{},
      headers: key == null ? null : {'Idempotency-Key': key},
    ),
  );

  static Future<DownloadedFile> file(
    ApiClient api,
    String organization,
    String tail, {
    required Set<String> allowed,
  }) => _clear(
    () => api.fetchFile(path(organization, tail), allowedContentTypes: allowed),
  );

  static Future<T> _clear<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (error) {
      if (error.isForbidden && error.code == twoFactorCode) {
        throw ApiException(
          statusCode: error.statusCode,
          message: twoFactorMessage,
          code: error.code,
        );
      }
      rethrow;
    }
  }
}
