import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';

/// Pastille d'initiales des mandats (.av) : fond blanc, filet d'accent clair.
class const MandateAvatar({
  super.key,
  required final String initials,
  final double size = 44,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: KitColors.card,
        shape: BoxShape.circle,
        border: Border.all(
          color: EgBrightness.pick(
            const Color(0xFFBFD8DF),
            EgTokens.darkBorderToggle,
          ),
          width: 1.5,
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size >= 44 ? 15 : 12,
          fontWeight: FontWeight.w600,
          color: KitColors.accentDark,
        ),
      ),
    ),
  );
}
