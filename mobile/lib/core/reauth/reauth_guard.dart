import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../widgets/app_sheet.dart';
import 'reauth_service.dart';
import 'reauth_sheet.dart';

/// Exécute une action protégée côté API. Sur `reauthentication_required`,
/// ouvre la feuille de confirmation puis rejoue l'action une seule fois ;
/// renvoie null si l'utilisateur renonce.
abstract final class ReauthGuard() {
  static const requiredCode = 'reauthentication_required';

  static bool isRequired(Object error) =>
      error is ApiException && error.isForbidden && error.code == requiredCode;

  static Future<T?> run<T>(
    BuildContext context,
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on ApiException catch (error) {
      if (!isRequired(error)) rethrow;
    }
    if (!context.mounted) return null;
    final service = ReauthService(api: context.read<ApiClient>());
    final proven = await showAppSheet<bool>(
      context,
      builder: (_) => ReauthSheet(service: service),
    );
    if (proven != true) return null;
    return action();
  }

  /// Comme [run] pour une écriture : l'utilisateur qui renonce à prouver son
  /// identité déclenche [ReauthDeclined], jamais un succès silencieux.
  static Future<void> runWrite(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    var done = false;
    await run<void>(context, () async {
      await action();
      done = true;
    });
    if (!done) throw const ReauthDeclined();
  }
}

/// Écriture abandonnée : la preuve d'identité demandée n'a pas été donnée.
class const ReauthDeclined() implements Exception {}
