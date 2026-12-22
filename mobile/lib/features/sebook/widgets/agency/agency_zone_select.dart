import 'package:flutter/material.dart';

import '../home/home_style.dart';
import '../public/public_style.dart';

/// Sélecteur de zone (`.stf-b`) : la zone choisie ou « Toute zone », bordure
/// d'accent quand un filtre est posé. Ouvre la feuille de choix.
class const AgencyZoneSelect({
  super.key,
  required final String label,
  required final bool active,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = active ? HomeColors.accentDark : HomeColors.text;
    return Semantics(
      button: true,
      label: 'Zone : $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: PublicLayout.tapTarget,
            maxWidth: MediaQuery.sizeOf(context).width * .5,
          ),
          child: Center(
            child: Container(
              height: 36,
              padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
              decoration: BoxDecoration(
                color: HomeColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: active ? HomeColors.accent : PublicColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                  Icon(
                    PublicIcons.chevronDown,
                    size: 13,
                    color: active
                        ? HomeColors.accent
                        : PublicColors.selectChevron,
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
