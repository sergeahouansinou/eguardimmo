import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Note de la planche (`.note`) : icône teintée, texte discret.
class const SettingsHint({
  super.key,
  required final String text,
  final IconData icon = AgIcons.info,
  Color? iconColor,
}) extends StatelessWidget {
  final Color? _iconColor = iconColor;
  Color get iconColor => _iconColor ?? AgC.ok;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: iconColor),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, height: 16 / 12, color: AgC.muted),
          ),
        ),
      ],
    );
  }
}
