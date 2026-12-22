import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';
import '../../utils/history_dates.dart';
import 'booking_status_style.dart';
import 'history_place_line.dart';
import 'history_thumb.dart';

String bookingPlace(Booking booking) {
  final listing = booking.listing;
  return [?listing?.city, ?listing?.hostName].join(' · ');
}

String bookingTitle(Booking booking) =>
    booking.listing?.title ?? 'Logement indisponible';

/// Carte `.bk` de l'historique : vignette 72 px, titre et statut, lieu,
/// dates, durée et total.
class const BookingRow({
  super.key,
  required final Booking booking,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = bookingPlace(booking);
    return PlancheTappable(
      onTap: onTap,
      fill: true,
      minHeight: 0,
      focusRadius: 0,
      semanticLabel: 'Détail de la réservation ${bookingTitle(booking)}',
      builder: (context, pressed) => ColoredBox(
        color: pressed ? PlancheColors.pressed : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const HistoryThumb(width: 72, height: 88),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            bookingTitle(booking),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlancheText.t1.copyWith(
                              fontSize: 13,
                              height: 18 / 13,
                            ),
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
                    if (place.isNotEmpty) HistoryPlaceLine(text: place),
                    const SizedBox(height: 4),
                    Text(
                      HistoryDates.range(booking.checkIn, booking.checkOut),
                      style: PlancheText.t2,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          '${HistoryDates.nights(booking.nights)} · '
                          '${HistoryDates.guests(booking.guests)}',
                          style: PlancheText.t3,
                        ),
                        Text(
                          booking.total.text,
                          style: PlancheText.amt.copyWith(
                            fontSize: 14,
                            height: 20 / 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
