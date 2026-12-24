import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_style.dart';

/// Ligne du hub (`.pt`) : pastille d'icône, titre, sous-titre, badge éventuel,
/// chevron.
class const SettingsTile({
  super.key,
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final VoidCallback onTap,
  final String? badge,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [title, subtitle, ?badge].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0x1A1A6F84),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: AgC.accent),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.title,
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.caption,
                      ),
                    ],
                  ),
                ),
                if (badge case final badge?)
                  AgBadge(label: badge, tone: AgTone.warn),
                const Icon(AgIcons.chevronRight, size: 16, color: AgC.chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
