import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import '../models/home_blocks.dart';
import 'dash_parts.dart';

const _days = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];

/// Sept barres, une par jour de la semaine en cours : nombre d'événements du
/// planning ; la barre du jour est pleine.
class const WeekBars({
  super.key,
  required final List<WeekEvent> events,
  required final DateTime now,
}) extends StatelessWidget {
  static List<int> counts(List<WeekEvent> events) {
    final counts = List.filled(7, 0);
    for (final event in events) {
      final day = DateTime.tryParse(event.day);
      if (day != null) counts[day.weekday - 1]++;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final values = counts(events);
    final peak = values.fold<int>(1, (a, b) => b > a ? b : a);
    return DashCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            for (var i = 0; i < 7; i++)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 44),
                  child: Semantics(
                    label:
                        '${_days[i]} : ${values[i]} événement${values[i] > 1 ? 's' : ''}',
                    excludeSemantics: true,
                    child: Column(
                      spacing: 6,
                      children: [
                        SizedBox(
                          height: 100,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              widthFactor: 1,
                              heightFactor: values[i] == 0
                                  ? .04
                                  : (values[i] / peak).clamp(.08, 1),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: i == now.weekday - 1
                                      ? AgColors.accent
                                      : const Color(0x381A6F84),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          _days[i],
                          maxLines: 1,
                          style: AgText.of(11, 14, color: AgColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
