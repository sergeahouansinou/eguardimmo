import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/initials.dart';

/// Pastille d'initiales : l'API ne fournit pas de photo pour un locataire.
class const PartyAvatar({
  super.key,
  required final String name,
  final double size = 40,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
        child: Text(
          initialsOf(name),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: p.onPrimarySoft,
            fontWeight: FontWeight.w700,
            fontSize: size * .36,
          ),
        ),
      ),
    );
  }
}
