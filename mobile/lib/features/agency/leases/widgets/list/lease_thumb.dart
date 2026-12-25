import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../kit/kit_style.dart';
import 'lease_icons.dart';

class const LeaseThumb({super.key, final double size = 44})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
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
          LeaseIcons.house,
          size: size * .46,
          color: KitColors.accent.withValues(alpha: .75),
        ),
      ),
    );
  }
}
