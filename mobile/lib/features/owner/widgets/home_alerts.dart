import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';

class const HomeAlertData({
  required final IconData icon,
  required final Color color,
  required final String title,
  required final String detail,
  required final String badge,
  required final VoidCallback onTap,
}) {}

/// Alerte du tableau de bord : icône, deux lignes, étiquette et chevron.
class const HomeAlert({super.key, required final HomeAlertData alert})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${alert.title}. ${alert.detail}. ${alert.badge}',
      excludeSemantics: true,
      child: Material(
        color: HomeColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: HomeColors.control),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alert.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              spacing: 10,
              children: [
                Icon(alert.icon, size: 20, color: alert.color),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(alert.title, style: SpText.strong),
                      Text(alert.detail, style: SpText.support),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          alert.badge,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: alert.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(SpIcons.chevron, size: 16, color: HomeColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
