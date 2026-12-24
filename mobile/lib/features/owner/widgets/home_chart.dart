import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/space_style.dart';
import 'owner_text.dart';

class const HomeBar({
  required final DateTime month,
  required final Money value,
}) {}

/// Loyers encaissés sur six mois : barres proportionnelles au plus haut mois,
/// le dernier mois étant celui en cours.
class const HomeBarChart({super.key, required final List<HomeBar> bars})
    extends StatelessWidget {
  static const _plot = 76.0;

  @override
  Widget build(BuildContext context) {
    final peak = bars.fold(
      0,
      (top, bar) => bar.value.minor > top ? bar.value.minor : top,
    );
    final first = bars.first.month;
    final last = bars.last.month;
    final summary = [
      for (final bar in bars)
        '${SpDates.monthName(bar.month)} ${bar.value.text}',
    ].join(', ');
    return Semantics(
      label:
          'Loyers encaissés de ${SpDates.monthName(first).toLowerCase()} à ${SpDates.monthYear(last).toLowerCase()} : $summary (${SpDates.monthName(last).toLowerCase()} en cours)',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: SizedBox(
          height: 96,
          child: Row(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final bar in bars)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 6,
                    children: [
                      Container(
                        width: double.infinity,
                        height: peak == 0
                            ? 0
                            : _plot * bar.value.minor.clamp(0, peak) / peak,
                        decoration: const BoxDecoration(
                          color: HomeColors.pin,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                        ),
                      ),
                      Text(
                        shortMonth(bar.month),
                        maxLines: 1,
                        style: SpText.tiny,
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
