import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Ligne de rattachement (`.li`) : icône, légende discrète au-dessus de la
/// valeur, chevron. Sans [onTap] elle reste une simple mention.
class const PlanningLinkRow({
  super.key,
  required final IconData icon,
  required final String caption,
  required final String value,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 12,
          children: [
            PlancheIco(icon: icon),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(caption, style: PlancheText.t3),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t1,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const ExcludeSemantics(
                child: Icon(
                  PlancheIcons.chevron,
                  size: 16,
                  color: PlancheColors.chevron,
                ),
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: '$caption : $value',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
