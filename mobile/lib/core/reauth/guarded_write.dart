import 'package:flutter/widgets.dart';

import '../services/api_exception.dart';
import '../services/app_logger.dart';
import '../state/async_view_model.dart';
import '../utils/api_error_text.dart';
import 'reauth_guard.dart';

sealed class const GuardedOutcome();

final class const GuardedDone<T>(final T? value) extends GuardedOutcome;

/// La personne a renoncé à prouver son identité : rien n'a été écrit.
final class const GuardedCancelled() extends GuardedOutcome;

final class const GuardedRefused(
  final String message, {
  final int? status,
  final String? code,
  final Map<String, List<String>> fieldErrors = const {},
}) extends GuardedOutcome;

/// Écriture d'écran : exécute [action] (sous [ReauthGuard] si [reauth]) et
/// range le résultat en trois cas explicites, sans jamais avaler une panne.
/// Sous garde, [action] renvoie une valeur non nulle (null = renoncement).
Future<GuardedOutcome> guardedWrite<T extends Object>(
  BuildContext context,
  Future<T> Function() action, {
  bool reauth = false,
}) async {
  try {
    if (!reauth) return GuardedDone<T>(await action());
    final value = await ReauthGuard.run<T>(context, action);
    return value == null ? const GuardedCancelled() : GuardedDone<T>(value);
  } on ApiException catch (error) {
    return GuardedRefused(
      ApiErrorText.of(error),
      status: error.statusCode,
      code: error.code,
      fieldErrors: error.fieldErrors,
    );
  } on Exception catch (error, stack) {
    const AppLogger().error('Écriture impossible', error: error, stack: stack);
    return const GuardedRefused(AsyncViewModel.genericFailure);
  }
}
