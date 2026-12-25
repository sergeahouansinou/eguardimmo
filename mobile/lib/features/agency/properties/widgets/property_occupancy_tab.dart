import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_style.dart';
import '../viewmodels/property_occupancy.dart';
import 'lot_blocks.dart';
import 'lot_controls.dart';

/// Occupation : part de lots loués, barre de progression et calendrier des
/// trente prochains jours.
class const PropertyOccupancyTab(final PropertyOccupancy occupancy, {super.key})
    extends StatelessWidget {
  static Color get _freeDay =>
      EgBrightness.pick(const Color(0xFFD9E1E3), EgTokens.darkBorderDefault);
  static const _reservedDay = Color(0x661A6F84);

  Color _colorOf(OccupationDay day) => switch (day) {
    OccupationDay.rented => AgColors.accent,
    OccupationDay.reserved => _reservedDay,
    OccupationDay.free => _freeDay,
  };

  @override
  Widget build(BuildContext context) {
    final status = occupancy.active == 0
        ? null
        : occupancy.occupied == occupancy.active
        ? 'Occupé'
        : occupancy.occupied == 0
        ? 'Libre'
        : 'Partiellement occupé';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        LotSectionTitle(
          'Occupation',
          trailing: status == null
              ? null
              : LotBadge(
                  status,
                  tone: occupancy.occupied == occupancy.active
                      ? LotBadgeTone.ok
                      : LotBadgeTone.info,
                ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                '${occupancy.occupied} / ${occupancy.active} lots occupés',
                style: AgText.of(12, 16, color: AgColors.muted),
              ),
            ),
            Text(
              '${occupancy.percent} %',
              style: AgText.of(18, 24, weight: FontWeight.w600),
            ),
          ],
        ),
        Semantics(
          container: true,
          excludeSemantics: true,
          label: 'Taux d’occupation ${occupancy.percent} %',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(color: AgColors.accentTint),
                  ),
                  FractionallySizedBox(
                    widthFactor: occupancy.percent / 100,
                    child: ColoredBox(color: AgColors.accent),
                  ),
                ],
              ),
            ),
          ),
        ),
        const LotSectionTitle('Calendrier (30 j)'),
        Semantics(
          container: true,
          excludeSemantics: true,
          label: 'Occupation sur 30 jours',
          child: LayoutBuilder(
            builder: (context, box) {
              final side = (box.maxWidth - 6 * 4) / 7;
              return Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final day in occupancy.days)
                    SizedBox.square(
                      dimension: side,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _colorOf(day),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _Legend('Loué', AgColors.accent),
            _Legend('Réservé', _reservedDay),
            _Legend('Libre', _freeDay),
          ],
        ),
      ],
    );
  }
}

class const _Legend(final String label, final Color color)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      SizedBox.square(
        dimension: 10,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      Text(label, style: AgText.of(12, 16, color: AgColors.muted)),
    ],
  );
}
