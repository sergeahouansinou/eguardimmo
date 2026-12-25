import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/reservation.dart';
import 'reservation_icons.dart';

class const ReservationRow({
  super.key,
  required final Reservation reservation,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final who =
        '${r.travelerFirstName} · ${ReservationFormat.guests(r.guests)}';
    final dates =
        '${ReservationFormat.shortDay(r.checkIn)} → '
        '${ReservationFormat.shortDay(r.checkOut)} · '
        '${ReservationFormat.nights(r.nights)}';
    final refund = r.refundNote;
    return Semantics(
      button: true,
      label:
          '$who, ${r.status.label}, ${r.unitTitle}, $dates, ${r.total.text}'
          '${refund == null ? '' : ', $refund'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 6,
                      children: [
                        Flexible(
                          child: Text(
                            r.status.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w600,
                              color: r.status.tone,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            r.reference,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.tiny,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.title,
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        Icon(
                          ReservationIcons.unit,
                          size: 14,
                          color: KitColors.muted,
                        ),
                        Expanded(
                          child: Text(
                            r.unitTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                        ),
                      ],
                    ),
                    LayoutBuilder(
                      builder: (context, box) => Row(
                        spacing: 8,
                        children: [
                          Icon(
                            ReservationIcons.calendar,
                            size: 14,
                            color: KitColors.muted,
                          ),
                          Expanded(
                            child: Text(
                              dates,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KitText.sub,
                            ),
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: box.maxWidth * .4,
                            ),
                            child: Text(
                              r.total.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KitText.title.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (refund != null)
                      Text(
                        refund,
                        style: KitText.tiny.copyWith(color: KitColors.night),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 34,
              child: Icon(
                ReservationIcons.next,
                size: 15,
                color: EgBrightness.pick(
                  const Color(0xFF9AAAAE),
                  EgTokens.darkTextSubtle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
