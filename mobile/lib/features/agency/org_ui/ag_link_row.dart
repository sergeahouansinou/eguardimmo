import 'package:flutter/material.dart';

import 'ag_style.dart';

/// Ligne d'accès à un autre écran dans un registre : icône, libellé, aide et
/// chevron.
class const AgLinkRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final String hint,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, $hint',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: AgLayout.rowPadding,
            child: Row(
              spacing: 12,
              children: [
                Icon(icon, size: 20, color: AgC.accentDark),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AgText.title),
                      Text(hint, style: AgText.caption),
                    ],
                  ),
                ),
                const Icon(AgIcons.chevronRight, size: 18, color: AgC.chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
