import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Actions réparties de part et d'autre ; elles passent à la ligne plutôt
/// que de déborder sur un écran étroit ou un texte agrandi.
class const ActionRow({
  super.key,
  required final List<Widget> children,
  final WrapAlignment alignment = WrapAlignment.spaceBetween,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: alignment,
    spacing: AppSpacing.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: AppSpacing.xxs,
    children: children,
  );
}
