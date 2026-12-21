import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/api_error_text.dart';

abstract final class ListingErrors() {
  static const staleVersion = 'listing_stale_version';
  static const archived = 'listing_archived';
  static const incomplete = 'listing_incomplete';
  static const cityInvalid = 'listing_city_invalid';

  static String text(ApiException error) => switch (error.code) {
    staleVersion =>
      'Cette annonce a été modifiée entre-temps. Vérifiez sa dernière version '
          'puis recommencez.',
    archived =>
      'Une annonce archivée ne se modifie plus : republiez-la d’abord.',
    cityInvalid =>
      'Cette ville n’existe pas dans le référentiel : choisissez-la dans la '
          'liste de recherche.',
    _ => ApiErrorText.of(error),
  };
}
