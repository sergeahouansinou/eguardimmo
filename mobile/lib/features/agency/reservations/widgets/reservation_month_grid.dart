import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/reservation.dart';
import '../models/reservation_calendar.dart';
import '../models/reservation_status.dart';

class const ReservationMonthGrid({
  super.key,
  required final ReservationMonth month,
  required final List<Reservation> reservations,
  required final DateTime selected,
  required final DateTime today,
  required final ValueChanged<DateTime> onSelect,
}) extends StatelessWidget {
  static const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final rows = month.cellCount ~/ 7;
    return Column(
      spacing: 2,
      children: [
        ExcludeSemantics(
          child: Row(
            spacing: 2,
            children: [
              for (final letter in _weekdays)
                Expanded(
                  child: SizedBox(
                    height: 24,
                    child: Center(
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: KitColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var row = 0; row < rows; row++)
          Row(
            spacing: 2,
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _cell(row * 7 + col - month.leadingBlanks)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int index) {
    final number = index + 1;
    if (number < 1 || number > month.daysInMonth) {
      return const SizedBox(height: 46);
    }
    final day = month.day(number);
    final dots = month.dotsOn(reservations, day);
    return _DayCell(
      day: day,
      dots: dots,
      today: day == today,
      selected: day == selected,
      onTap: () => onSelect(day),
    );
  }
}

class const _DayCell({
  required final DateTime day,
  required final List<ReservationStatus> dots,
  required final bool today,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label =
        ReservationFormat.shortDay(day) +
        (dots.isEmpty ? '' : ', ${ReservationFormat.stays(dots.length)}');
    final fill = selected
        ? KitColors.accentFill
        : today
        ? KitColors.accent.withValues(alpha: .2)
        : null;
    final ink = selected
        ? KitColors.onAccent
        : today
        ? KitColors.accentDark
        : KitColors.text;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 23,
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 3,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected || today
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    for (final status in dots)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: status.dot,
                          shape: BoxShape.circle,
                        ),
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

class const ReservationLegend({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 4,
    children: [
      for (final status in const [
        ReservationStatus.pendingPayment,
        ReservationStatus.confirmed,
        ReservationStatus.completed,
      ])
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: status.dot,
                shape: BoxShape.circle,
              ),
            ),
            Flexible(
              child: Text(
                status.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KitText.tiny,
              ),
            ),
          ],
        ),
    ],
  );
}
