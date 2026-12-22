import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Bouton principal du pied dont l'icône suit le libellé (« Continuer : X ›»).
class const WizardDockButton({
  super.key,
  required final String label,
  required final IconData trailing,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final ink = enabled ? AgColors.white : AgColors.disabled;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: enabled ? AgColors.accent : const Color(0xFFE3EAEC),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.of(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                    Icon(trailing, size: 18, color: ink),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
