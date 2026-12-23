import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../models/ownership_transfer.dart';

abstract final class TransferLabels() {
  /// « 18 nov. 2026 à 14:32 », à l'heure de l'appareil.
  static String initiated(DateTime value) => DateFormat(
    "d MMM yyyy 'à' HH:mm",
    Formatters.locale,
  ).format(value.toLocal());

  /// « dans 5 jours » tant que le transfert attend ; « Traité » une fois
  /// répondu, « Expiré » après l'échéance.
  static String expiry(OwnershipTransfer transfer, {required DateTime now}) {
    switch (transfer.status) {
      case TransferStatus.expired:
        return 'Expiré';
      case TransferStatus.accepted ||
          TransferStatus.refused ||
          TransferStatus.cancelled:
        return 'Traité';
      case TransferStatus.pending:
        final left = transfer.expiresAt.difference(now);
        if (left.inHours < 1) return 'dans moins d’une heure';
        if (left.inHours < 24) return 'dans ${left.inHours} h';
        final days = (left.inHours / 24).ceil();
        return days == 1 ? 'dans 1 jour' : 'dans $days jours';
    }
  }
}
