import 'package:flutter/material.dart';

import 'ag_reg.dart';
import 'ag_style.dart';

class const AgExpressAction({
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
});

/// Barre « Remplir plus vite » (`.xp`) : actions d'accélération côte à côte,
/// puis, après usage, un message avec « Annuler ».
class const AgExpressBar({
  super.key,
  required final List<AgExpressAction> actions,
  final String? message,
  final VoidCallback? onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Remplir plus vite',
      child: DecoratedBox(
        decoration: agFrame(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AgLayout.radius - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0)
                        const VerticalDivider(width: 1, color: AgC.line),
                      Expanded(child: _Action(action: actions[i])),
                    ],
                  ],
                ),
              ),
              if (message case final message?) ...[
                const AgRule(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 4, 0),
                  child: Row(
                    spacing: 8,
                    children: [
                      const Icon(AgIcons.undo, size: 16, color: AgC.ok),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Text(
                            message,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              color: AgC.text2,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onUndo,
                        child: const Text(
                          'Annuler',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AgC.accentDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _Action({required final AgExpressAction action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: action.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(action.icon, size: 21, color: AgC.accentDark),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 14 / 12,
                    fontWeight: FontWeight.w600,
                    color: AgC.accentDark,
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
