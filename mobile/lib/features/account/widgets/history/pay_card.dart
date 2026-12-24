import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';
import '../../utils/history_dates.dart';
import 'booking_row.dart';
import 'history_place_line.dart';
import 'history_thumb.dart';

/// Carte `.pd` d'une réservation à payer : vignette, titre, lieu, dates,
/// total, bandeau d'échéance et actions.
class const PayCard({
  super.key,
  required final Booking booking,
  required final bool cancelling,
  required final VoidCallback onPay,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = bookingPlace(booking);
    final limit = booking.expiresAt;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const HistoryThumb(width: 64, height: 64, radius: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bookingTitle(booking),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1.copyWith(
                        fontSize: 13,
                        height: 18 / 13,
                      ),
                    ),
                    if (place.isNotEmpty) HistoryPlaceLine(text: place),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '${HistoryDates.range(booking.checkIn, booking.checkOut)} · '
                        '${HistoryDates.nights(booking.nights)}',
                        style: PlancheText.t2,
                      ),
                    ),
                    Text(booking.total.text, style: PlancheText.amt),
                  ],
                ),
              ),
            ],
          ),
          if (limit != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: PlancheTone.warning.tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  spacing: 6,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(
                        PlancheIcons.clock,
                        size: 14,
                        color: PlancheColors.warning,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'À finaliser avant le ${HistoryDates.deadline(limit)}',
                        style: PlancheText.t2.copyWith(
                          color: PlancheColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 2,
                child: PlancheGhostButton(
                  label: 'Payer ${booking.total.text}',
                  expanded: true,
                  onPressed: cancelling ? null : onPay,
                ),
              ),
              PlancheTextButton(
                label: 'Annuler',
                tone: PlancheTextTone.danger,
                onPressed: cancelling ? null : onCancel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
