import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_style.dart';

/// Bouton secondaire en pilule blanche de 50 px à liseré teal : l'action seule
/// d'un pied flottant (`.btn2` unique dans `.dock`).
class const AgPillButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? AgC.accentDark : AgC.onDisabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AgC.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: enabled
                ? EgBrightness.pick(
                    const Color(0xFFBFD8DF),
                    EgTokens.darkBorderToggle,
                  )
                : AgC.box,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (icon != null) Icon(icon, size: 18, color: color),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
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
