import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Initiales sur fond teinté (`.av`) : rond par défaut, carré arrondi avec
/// [radius].
class const MemberAvatar({
  super.key,
  required final String initials,
  final double size = 44,
  final double fontSize = 15,
  final double? radius,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AgC.accentTint,
          shape: radius == null ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: radius == null ? null : BorderRadius.circular(radius!),
        ),
        child: Text(
          initials,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: AgC.accentDark,
          ),
        ),
      ),
    );
  }
}
