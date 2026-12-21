import '../../../../../core/services/api_exception.dart';
import '../../../../../core/utils/api_error_text.dart';

/// Messages d'un refus d'accès à la facturation : l'écran explique le refus,
/// il n'envoie jamais ailleurs.
abstract final class InvoicingErrors() {
  static String message(ApiException error) {
    if (!error.isForbidden) return ApiErrorText.of(error);
    return switch (error.code) {
      'invoicing_agency_only' =>
        'La facturation est réservée aux organisations de type agence.',
      'role_forbidden' =>
        'Votre rôle ne donne pas accès à cette opération de facturation. '
            'Demandez à un responsable de l’agence de la faire.',
      'feature_not_in_plan' =>
        'La facturation n’est pas incluse dans l’abonnement de cette agence : '
            'l’écriture est refusée, la consultation reste possible.',
      _ => error.message,
    };
  }
}
