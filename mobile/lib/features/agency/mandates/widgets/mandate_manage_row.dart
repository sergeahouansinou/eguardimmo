import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import 'mandate_icons.dart';

/// Ligne d'action de « Gestion du mandat » (.li) : icône, libellé, chevron.
class const MandateManageRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger ? KitColors.error : KitColors.text;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                spacing: 12,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: danger ? KitColors.error : KitColors.muted,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: KitText.title.copyWith(color: color),
                    ),
                  ),
                  const Icon(
                    MandateIcons.chevron,
                    size: 14,
                    color: KitColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
