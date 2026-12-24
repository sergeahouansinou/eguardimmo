import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';

String bookingCancelText(Booking booking) {
  final policy = booking.cancellationPolicy.label.toLowerCase();
  if (booking.status == BookingStatus.pendingPayment) {
    return 'Aucun paiement n’a été encaissé : l’annulation libère simplement les dates.';
  }
  final refund = booking.refundEstimate;
  if (refund != null && refund.minor > 0) {
    return 'Vous serez remboursé de ${refund.text} selon la politique $policy.';
  }
  return 'Selon la politique $policy, aucun remboursement n’est possible à cette date.';
}

/// Dialogue `.dlg` de confirmation d'annulation : le montant remboursé est
/// celui que calcule le serveur.
Future<bool> confirmBookingCancel(BuildContext context, Booking booking) async {
  final confirmed = await showPlancheDialog<bool>(
    context,
    title: 'Annuler la réservation',
    message: bookingCancelText(booking),
    icon: PlancheIcons.exclamationmarkTriangle,
    iconTone: PlancheTone.danger,
    actions: [
      Builder(
        builder: (dialog) => PlancheTextButton(
          label: 'Conserver',
          tone: PlancheTextTone.neutral,
          onPressed: () => Navigator.of(dialog).pop(false),
        ),
      ),
      Builder(
        builder: (dialog) => PlancheTextButton(
          label: 'Annuler la réservation',
          tone: PlancheTextTone.danger,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ),
    ],
  );
  return confirmed ?? false;
}
