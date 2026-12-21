import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/api_error_text.dart';

/// Explications en clair des refus propres aux vues de rapports.
abstract final class AnalyticsMessages() {
  static const forbidden =
      'Cette vue n’est pas accessible : le module Rapports ou Mandats n’est pas '
      'inclus dans l’abonnement de l’agence, ou votre rôle ne la permet pas. '
      'Demandez au propriétaire de l’agence de vérifier l’abonnement et vos droits.';
  static const tooLarge =
      'Cette vue dépasse le nombre de lots autorisé. Choisissez un mandant ou '
      'un immeuble, ou raccourcissez la période.';
  static const exportForbidden =
      'Votre rôle ne permet pas l’export : il est réservé au propriétaire, à '
      'l’administrateur et au comptable de l’agence.';
  static const exportTooLarge =
      'L’export est trop volumineux. Choisissez un mandant ou un immeuble pour le réduire.';

  static String read(ApiException error) {
    if (error.isForbidden) return forbidden;
    if (error.code == 'finance_too_large') return tooLarge;
    return ApiErrorText.of(error);
  }

  static String export(ApiException error) {
    if (error.isForbidden) return exportForbidden;
    if (error.code == 'export_too_large') return exportTooLarge;
    return ApiErrorText.of(error);
  }
}
