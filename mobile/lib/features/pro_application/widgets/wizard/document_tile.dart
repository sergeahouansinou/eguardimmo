import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Pièce à fournir `.dp` : bouton de 56 px minimum. Vide, il invite à ajouter ;
/// rempli (cerclé de teal), il annonce le fichier et se retire d'un toucher.
class const DocumentTile({
  super.key,
  required final IconData icon,
  required final String title,
  required final String hint,
  required final bool filled,
  required final bool invalid,
  required final VoidCallback onTap,
  final String filledTitle = 'Fichier sélectionné',
  final String filledHint = 'Touchez pour retirer',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final edge = filled
        ? PlancheColors.accent
        : (invalid ? PlancheColors.error : Colors.transparent);
    return PlancheTappable(
      onTap: onTap,
      minWidth: 0,
      minHeight: 56,
      fill: true,
      focusRadius: 12,
      semanticLabel: filled ? '$filledTitle. $filledHint' : '$title. $hint',
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: filled
              ? const Color(0x0F1A6F84)
              : (pressed ? PlancheColors.pressed : Colors.transparent),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: edge),
        ),
        child: Row(
          spacing: 10,
          children: [
            SizedBox.square(
              dimension: 40,
              child: Center(
                child: ExcludeSemantics(
                  child: Icon(
                    filled ? PlancheIcons.checkmark : icon,
                    size: 20,
                    color: PlancheColors.accentDark,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    filled ? filledTitle : title,
                    style: PlancheText.t1.copyWith(fontSize: 13),
                  ),
                  Text(filled ? filledHint : hint, style: PlancheText.t3),
                ],
              ),
            ),
            ExcludeSemantics(
              child: Icon(
                filled ? PlancheIcons.checkmarkCircleFill : PlancheIcons.plus,
                size: 18,
                color: filled ? PlancheColors.okDark : PlancheColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
