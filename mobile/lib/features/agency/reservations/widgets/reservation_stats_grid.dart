import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import '../models/reservation_stats.dart';

class const ReservationStatsGrid({
  super.key,
  required final ReservationStats stats,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cells = [
      (stats.arrivalsToday, 'Arrivées aujourd’hui'),
      (stats.departuresToday, 'Départs aujourd’hui'),
      (stats.toPay, 'À payer'),
      (stats.inStay, 'En séjour'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: KitColors.line,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 1,
          children: [
            for (final (value, label) in cells)
              Expanded(
                child: Semantics(
                  container: true,
                  label: '$label : $value',
                  excludeSemantics: true,
                  child: ColoredBox(
                    color: KitColors.white,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            '$value',
                            style: KitText.title.copyWith(
                              fontSize: 18,
                              height: 24 / 18,
                            ),
                          ),
                          Text(
                            label,
                            style: KitText.tiny.copyWith(height: 13 / 11),
                          ),
                        ],
                      ),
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
