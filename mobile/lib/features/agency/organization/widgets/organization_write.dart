import 'package:flutter/widgets.dart';

import '../../../../core/reauth/guarded_write.dart';

/// Écriture d'un écran d'organisation : renvoie true une fois confirmée par le
/// serveur ; un refus est remis à [onFailure] avec son message.
Future<bool> organizationWrite<T extends Object>(
  BuildContext context,
  Future<T> Function() action, {
  required ValueChanged<String?> onFailure,
  bool reauth = false,
}) async {
  onFailure(null);
  final outcome = await guardedWrite<T>(context, action, reauth: reauth);
  switch (outcome) {
    case GuardedDone():
      return true;
    case GuardedRefused(:final message):
      onFailure(message);
      return false;
    case GuardedCancelled():
      return false;
  }
}
