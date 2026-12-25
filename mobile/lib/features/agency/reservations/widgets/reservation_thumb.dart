import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';
import 'reservation_icons.dart';

class const ReservationThumb({super.key, final double size = 56})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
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
      child: Icon(
        ReservationIcons.empty,
        size: size * .46,
        color: KitColors.accent.withValues(alpha: .75),
      ),
    ),
  );
}
