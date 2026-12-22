import 'package:flutter/material.dart';

import 'planche_style.dart';

/// En-tête de section `.sech` : titre de 13/18 w600 à gauche, action texte
/// facultative à droite. `rule` ajoute le filet qui suit le titre quand la
/// section ne contient pas de liste cadrée.
class const PlancheSectionHeader({
  super.key,
  required final String title,
  final Widget? action,
  final bool rule = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final trailing = action;
    return Padding(
      padding: EdgeInsets.only(
        top: trailing == null ? 14 : 5,
        left: 2,
        right: 2,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: Row(
          spacing: 12,
          children: [
            Flexible(
              fit: rule ? FlexFit.loose : FlexFit.tight,
              child: Semantics(
                header: true,
                child: Text(title, style: PlancheText.section),
              ),
            ),
            if (rule)
              const Expanded(
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: 1,
                    child: ColoredBox(color: PlancheColors.line),
                  ),
                ),
              ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
