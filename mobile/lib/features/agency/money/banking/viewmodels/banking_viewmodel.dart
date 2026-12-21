import 'dart:async';

import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';

/// Exécute une écriture protégée : l'écran fournit `ReauthGuard.runWrite`.
typedef ReauthRunner = Future<void> Function(Future<void> Function() action);

abstract class BankingViewModel<T>({super.logger}) extends AsyncViewModel<T> {
  static const twoFactorCode = 'two_factor_required';
  static const twoFactorMessage =
      'La double authentification est requise sur votre compte pour utiliser '
      'la banque. Activez-la depuis l’onglet Compte, puis réessayez.';

  @override
  String messageFor(ApiException error) =>
      error.isForbidden && error.code == twoFactorCode
      ? twoFactorMessage
      : error.message;
}

/// `(a, b).wait` enveloppe l'échec dans une `ParallelWaitError` que le
/// chargement ne reconnaît pas : on relance l'erreur d'origine (réseau, 403…).
Future<(A, B)> parallel2<A, B>(Future<A> first, Future<B> second) async {
  try {
    return await (first, second).wait;
  } on ParallelWaitError<(A?, B?), (AsyncError?, AsyncError?)> catch (error) {
    final cause = error.errors.$1 ?? error.errors.$2!;
    Error.throwWithStackTrace(cause.error, cause.stackTrace);
  }
}

Future<(A, B, C)> parallel3<A, B, C>(
  Future<A> first,
  Future<B> second,
  Future<C> third,
) async {
  try {
    return await (first, second, third).wait;
  } on ParallelWaitError<
    (A?, B?, C?),
    (AsyncError?, AsyncError?, AsyncError?)
  > catch (error) {
    final cause = error.errors.$1 ?? error.errors.$2 ?? error.errors.$3!;
    Error.throwWithStackTrace(cause.error, cause.stackTrace);
  }
}
