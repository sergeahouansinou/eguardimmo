import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Une action rapide : icône 22 en accent et libellé 12 en dessous.
class const PropertyQuickAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
}) {}

/// Barre des cinq actions rapides du bien, à parts égales.
class const PropertyQuickActions(
  final List<PropertyQuickAction> actions, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Actions rapides',
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final action in actions)
          Expanded(
            child: Semantics(
              button: true,
              label: action.label,
              excludeSemantics: true,
              child: InkWell(
                onTap: action.onTap,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      spacing: 4,
                      children: [
                        Icon(action.icon, size: 22, color: AgColors.accent),
                        Text(
                          action.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgText.of(12, 16, color: AgColors.text2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
