import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Bloc de la planche (`.card` + `.ct`) : intitulé en gras, contenu, filet bas ;
/// [dimmed] l'estompe et le rend inerte (réglage désactivé plus haut).
class const SettingsCard({
  super.key,
  required final List<Widget> children,
  final String? title,
  final bool dimmed = false,
  final bool ruled = true,
  final double gap = 10,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (title case final title?)
          Semantics(header: true, child: Text(title, style: AgText.section)),
        ...children,
      ],
    );
    return Opacity(
      opacity: dimmed ? .4 : 1,
      child: AbsorbPointer(
        absorbing: dimmed,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: ruled
                ? const Border(bottom: BorderSide(color: AgC.line))
                : null,
          ),
          child: content,
        ),
      ),
    );
  }
}
