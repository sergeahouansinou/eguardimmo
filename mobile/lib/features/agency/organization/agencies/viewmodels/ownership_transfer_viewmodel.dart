import 'package:flutter/foundation.dart';

import '../models/ownership_transfer.dart';

/// Aucune requête n'est émise : le serveur n'offre pas le transfert de
/// propriété. Chaque action consigne l'impossibilité, jamais un succès.
class OwnershipTransferViewModel({final PendingTransfer? pending})
    extends ChangeNotifier {
  String? _failure;

  String? get failure => _failure;

  void send() => _refuse(OwnershipTransferLimit.send);

  void resend() => _refuse(OwnershipTransferLimit.resend);

  void cancel() => _refuse(OwnershipTransferLimit.cancel);

  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    notifyListeners();
  }

  void _refuse(String message) {
    _failure = message;
    notifyListeners();
  }
}
