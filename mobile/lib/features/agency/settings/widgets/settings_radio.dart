import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';
import 'settings_icons.dart';

/// Choix unique d'une liste (`.rd`, rôle radio) : rond, intitulé et aide.
class const SettingsRadioRow({
  super.key,
  required final String label,
  required final String description,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '$label. $description',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  selected ? SettingsIcons.radioOn : SettingsIcons.radioOff,
                  size: 20,
                  color: selected ? AgC.accent : AgC.muted,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                          color: AgC.text,
                        ),
                      ),
                      Text(description, style: AgText.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
