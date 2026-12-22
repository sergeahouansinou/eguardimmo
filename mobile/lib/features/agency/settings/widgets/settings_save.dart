import 'package:flutter/widgets.dart';

import '../../../../core/reauth/guarded_write.dart';

/// Exécute une écriture de paramètres. Renvoie null quand le serveur l'a
/// confirmée, sinon le message à afficher : la première erreur de champ du
/// serveur, à défaut son message général.
Future<String?> saveSettings(
  BuildContext context,
  Future<void> Function() action,
) async {
  final outcome = await guardedWrite<bool>(context, () async {
    await action();
    return true;
  });
  return switch (outcome) {
    GuardedRefused(:final message, :final fieldErrors) =>
      fieldErrors.values.expand((errors) => errors).firstOrNull ?? message,
    _ => null,
  };
}
