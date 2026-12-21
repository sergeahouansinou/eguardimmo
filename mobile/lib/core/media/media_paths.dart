import '../utils/path_ids.dart';

/// Chemins des médias servis par l'API (relatifs à `API_BASE_URL`), à passer
/// à `AuthImage` ou à `MediaRepository`. Les identifiants sont encodés ici :
/// aucun appelant ne doit les concaténer lui-même.
abstract final class MediaPaths() {
  static String orgLogo(String organization, {String? version}) {
    final path = '/org/${PathIds.segment(organization)}/logo';
    return version == null
        ? path
        : '$path?v=${Uri.encodeQueryComponent(version)}';
  }

  static String userAvatar({String? version}) => version == null
      ? '/me/avatar'
      : '/me/avatar?v=${Uri.encodeQueryComponent(version)}';

  /// Fichier de la bibliothèque documentaire d'une agence (PDF, image…).
  static String orgDocument(String organization, String file) =>
      '/org/${PathIds.segment(organization)}/documents/files/${PathIds.segment(file)}/download';

  static String unitPhotos(String organization, String unit) =>
      '/org/${PathIds.segment(organization)}/units/${PathIds.segment(unit)}/photos';

  static String unitPhoto(String organization, String unit, String photo) =>
      '${unitPhotos(organization, unit)}/${PathIds.segment(photo)}/file';

  /// Pièce d'une intervention de l'espace agence (photo, devis, rapport…).
  static String interventionFile(
    String organization,
    String intervention,
    String file,
  ) =>
      '/org/${PathIds.segment(organization)}/interventions/${PathIds.segment(intervention)}/files/${PathIds.segment(file)}';

  static String? logoVersionOf(String? logoUrl) {
    if (logoUrl == null || logoUrl.isEmpty) return null;
    return Uri.tryParse(logoUrl)?.queryParameters['v'] ?? 'logo';
  }
}
