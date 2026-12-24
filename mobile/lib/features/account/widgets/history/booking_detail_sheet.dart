import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';
import '../../utils/history_dates.dart';
import 'booking_row.dart';
import 'booking_status_style.dart';

String bookingPolicyText(Booking booking) {
  final percent = booking.refundPercent;
  final label = booking.cancellationPolicy.label;
  return percent == null ? label : '$label · $percent % remboursé';
}

/// Feuille de détail d'une réservation (maquette 50). [onPay] et [onCancel]
/// s'exécutent après la fermeture de la feuille.
Future<void> showBookingDetail(
  BuildContext context, {
  required Booking booking,
  required bool canCancel,
  required VoidCallback onPay,
  required VoidCallback onCancel,
}) {
  final place = [
    ?booking.listing?.city,
    'Réf. ${booking.reference}',
  ].join(' · ');
  return showPlancheSheet<void>(
    context,
    title: bookingTitle(booking),
    subtitle: place,
    builder: (sheet) {
      void close() => Navigator.of(sheet).pop();
      final refund = booking.refund;
      return PlancheSheetPanel(
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  HistoryDates.range(booking.checkIn, booking.checkOut),
                  style: PlancheText.t2,
                ),
              ),
              Flexible(
                child: PlancheBadge(
                  label: booking.status.shortLabel,
                  tone: booking.status.tone,
                ),
              ),
            ],
          ),
          PlancheKeyValue(
            label:
                '${booking.nightly.text} × ${HistoryDates.nights(booking.nights)}',
            value: booking.subtotal.text,
          ),
          PlancheKeyValue(
            label: 'Frais de service',
            value: booking.serviceFee.text,
          ),
          const PlancheDivider(),
          PlancheKeyValue(
            label: 'Total',
            value: booking.total.text,
            tone: PlancheTone.ok,
          ),
          PlancheKeyValue(
            label: 'Annulation',
            value: bookingPolicyText(booking),
          ),
          if (refund != null)
            PlancheKeyValue(
              label: 'Remboursé',
              value: refund.text,
              tone: PlancheTone.ok,
            ),
          if (booking.status == BookingStatus.pendingPayment)
            PlancheButton(
              label: 'Finaliser le paiement',
              expanded: true,
              onPressed: () {
                close();
                onPay();
              },
            ),
          if (canCancel)
            PlancheGhostButton(
              label: 'Annuler la réservation',
              tone: PlancheGhostTone.danger,
              expanded: true,
              onPressed: () {
                close();
                onCancel();
              },
            ),
          Align(
            child: PlancheTextButton(label: 'Fermer', onPressed: close),
          ),
        ],
      );
    },
  );
}
