import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_tenancy.dart';
import 'lease_detail_atoms.dart';
import 'lease_detail_texts.dart';

KitTone _tone(PillTone tone) => switch (tone) {
  PillTone.success => KitTone.ok,
  PillTone.danger => KitTone.danger,
  PillTone.warning => KitTone.warning,
  PillTone.info => KitTone.info,
  _ => KitTone.neutral,
};

/// Carte héros : visuel du bien, statut, référence, loyer et lot.
class const LeaseHero({
  super.key,
  required final Lease lease,
  final LeaseTenancy? tenancy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rent = lease.rent ?? tenancy?.rent?.rent;
    final unit = lease.summary.mainUnit ?? lease.openUnits.firstOrNull?.unit;
    final place = [
      ?unit?.propertyName,
      if (tenancy?.address case final address? when address.isNotEmpty) address,
    ].join(' · ');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: KitColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 132, child: _HeroVisual()),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            child: Column(
              spacing: 4,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    LeaseBadge(
                      lease.phase.label,
                      tone: _tone(lease.phase.tone),
                    ),
                    Text(lease.reference, style: KitText.sub),
                  ],
                ),
                if (rent != null) _Price(rent: rent, lease: lease),
                if (place.isNotEmpty)
                  Text(place, textAlign: TextAlign.center, style: KitText.sub),
                if (unit?.reference case final reference?)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x1A1A6F84),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        reference,
                        style: TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w600,
                          color: KitColors.accentDark,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Price({required final Money rent, required final Lease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${rent.text} ${LeaseDetailTexts.perPeriod(lease.summary.periodicity)}',
    excludeSemantics: true,
    child: Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        children: [
          TextSpan(
            text: rent.text,
            style: TextStyle(
              fontSize: 28,
              height: 34 / 28,
              fontWeight: FontWeight.w700,
              color: KitColors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: ' ${LeaseDetailTexts.perPeriod(lease.summary.periodicity)}',
            style: TextStyle(
              fontSize: 14,
              height: 34 / 14,
              color: KitColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

class const _HeroVisual() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-.35, -1),
          end: const Alignment(.35, 1),
          colors: [
            EgBrightness.pick(
              const Color(0xFFEDF5F7),
              EgTokens.darkActionSubtle,
            ),
            EgBrightness.pick(
              const Color(0xFFDCE9ED),
              EgTokens.darkBorderDefault,
            ),
          ],
        ),
      ),
      child: Center(
        child: LayoutBuilder(
          builder: (context, box) {
            final side = (box.maxWidth * .44).clamp(0.0, 56.0);
            return SizedBox.square(
              dimension: side,
              child: const CustomPaint(painter: _HousePainter()),
            );
          },
        ),
      ),
    ),
  );
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    Offset p(double x, double y) => Offset(x * unit, y * unit);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = EgBrightness.pick(
        const Color(0xFF1A6F84),
        EgTokens.darkActionOnSubtle,
      ).withValues(alpha: .75);
    final roof = Path()
      ..moveTo(p(3, 10.5).dx, p(3, 10.5).dy)
      ..lineTo(p(12, 3).dx, p(12, 3).dy)
      ..lineTo(p(21, 10.5).dx, p(21, 10.5).dy);
    final wall = Path()
      ..moveTo(p(5, 9.2).dx, p(5, 9.2).dy)
      ..lineTo(p(5, 20).dx, p(5, 20).dy)
      ..lineTo(p(10.4, 20).dx, p(10.4, 20).dy);
    final side = Path()
      ..moveTo(p(19, 9.2).dx, p(19, 9.2).dy)
      ..lineTo(p(19, 11.8).dx, p(19, 11.8).dy);
    final leaf = Path()
      ..moveTo(p(12.4, 20.6).dx, p(12.4, 20.6).dy)
      ..cubicTo(
        p(12.4, 16.6).dx,
        p(12.4, 16.6).dy,
        p(14.9, 14.2).dx,
        p(14.9, 14.2).dy,
        p(19.6, 14.2).dx,
        p(19.6, 14.2).dy,
      )
      ..cubicTo(
        p(19.6, 18.7).dx,
        p(19.6, 18.7).dy,
        p(17.1, 20.6).dx,
        p(17.1, 20.6).dy,
        p(12.4, 20.6).dx,
        p(12.4, 20.6).dy,
      )
      ..close();
    final vein = Path()
      ..moveTo(p(12.4, 20.6).dx, p(12.4, 20.6).dy)
      ..cubicTo(
        p(13.6, 18.7).dx,
        p(13.6, 18.7).dy,
        p(14.9, 17.6).dx,
        p(14.9, 17.6).dy,
        p(16.6, 16.7).dx,
        p(16.6, 16.7).dy,
      );
    for (final path in [roof, wall, side, leaf, vein]) {
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}
