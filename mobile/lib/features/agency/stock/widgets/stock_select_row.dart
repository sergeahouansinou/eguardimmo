import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';

/// Valeur choisie dans une feuille : pictogramme facultatif (widget, pour les
/// glyphes eGuardImmo), texte tronqué, chevron vers le bas.
class const StockSelectRow({
  super.key,
  required final String text,
  required final VoidCallback? onTap,
  final Widget? leading,
  final bool placeholder = false,
  final double minHeight = 46,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: text,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Row(
          spacing: 8,
          children: [
            ?leading,
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgText.of(
                  14,
                  20,
                  color: placeholder ? AgColors.muted : AgColors.text,
                ),
              ),
            ),
            const Icon(AgIcons.chevronDown, size: 16, color: AgColors.muted),
          ],
        ),
      ),
    ),
  );
}
