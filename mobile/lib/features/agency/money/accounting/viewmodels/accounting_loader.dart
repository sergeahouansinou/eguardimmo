import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/api_error_text.dart';

/// Messages d'erreur communs de la comptabilité : un refus de droit est
/// expliqué en clair, jamais renvoyé vers le site.
abstract class AccountingLoader<T>({super.logger}) extends AsyncViewModel<T> {
  static const forbidden =
      'Votre rôle ne donne pas accès à la comptabilité de cette agence. '
      'Demandez un accès propriétaire, administrateur ou comptable.';
  static const twoFactorRequired =
      'Activez la double authentification sur votre compte pour utiliser '
      'cette fonction.';

  static String describe(ApiException error) {
    if (error.code == 'two_factor_required') return twoFactorRequired;
    if (error.isForbidden) return forbidden;
    return ApiErrorText.of(error);
  }

  @override
  String messageFor(ApiException error) => describe(error);
}

String? currencyChoice(Iterable<String> available, String? wanted) {
  final sorted = available.toSet().toList()..sort();
  if (wanted != null && sorted.contains(wanted)) return wanted;
  return sorted.firstOrNull;
}
