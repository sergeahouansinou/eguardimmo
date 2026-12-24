import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Lien texte centré suivi d'un chevron (`.txt` + flèche).
class const TrailingLink({
  super.key,
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AgC.accentDark,
                      ),
                    ),
                  ),
                  const Icon(
                    AgIcons.chevronRight,
                    size: 14,
                    color: AgC.accentDark,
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
