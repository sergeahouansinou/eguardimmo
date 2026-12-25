import 'package:flutter/material.dart';

import 'ag_style.dart';

BoxDecoration agFrame({Color? color}) => BoxDecoration(
  color: color ?? AgC.card,
  borderRadius: BorderRadius.circular(AgLayout.radius),
  border: Border.all(color: AgC.box),
);

/// Registre : un seul cadre blanc fin pour le groupe, un filet entre lignes.
/// Chaque enfant reçoit le remplissage 12/14 des planches sauf [padded] faux.
class const AgReg({
  super.key,
  required final List<Widget> children,
  final bool padded = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: agFrame(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const AgRule(),
              padded
                  ? Padding(padding: AgLayout.rowPadding, child: children[i])
                  : children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class const AgRule({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: AgC.line, child: const SizedBox(height: 1));
}

/// Titre de section : libellé, filet, action à droite.
class const AgSection({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 26),
        child: LayoutBuilder(
          builder: (context, box) {
            final share = trailing == null ? 1.0 : .6;
            final titleWidth = (box.maxWidth * share - 12).clamp(
              0.0,
              double.infinity,
            );
            return Row(
              spacing: 12,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: titleWidth),
                  child: Semantics(
                    header: true,
                    child: Text(title, style: AgText.section),
                  ),
                ),
                Expanded(
                  child: rule
                      ? Divider(height: 1, thickness: 1, color: AgC.line)
                      : const SizedBox.shrink(),
                ),
                if (trailing case final trailing?) Flexible(child: trailing),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Bloc sans cadre (`.card`) : lignes clé-valeur ou contenu libre.
class const AgCard({
  super.key,
  required final List<Widget> children,
  final bool framed = false,
  final EdgeInsets padding = const EdgeInsets.symmetric(vertical: 2),
  final double gap = 8,
  final CrossAxisAlignment alignment = CrossAxisAlignment.stretch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: alignment,
      spacing: gap,
      children: children,
    );
    if (!framed) return Padding(padding: padding, child: content);
    return DecoratedBox(
      decoration: agFrame(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: content,
      ),
    );
  }
}

/// Ligne clé-valeur : libellé discret à gauche, valeur en gras à droite.
class const AgKv({
  super.key,
  required final String label,
  required final String value,
  final Color? valueColor,
  final bool ruled = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: ruled ? Border(bottom: BorderSide(color: AgC.line)) : null,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  color: AgC.muted,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AgC.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Note discrète à icône (`.note`).
class const AgNote({
  super.key,
  required final String text,
  final IconData icon = AgIcons.info,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgC.muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: color),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, height: 16 / 12, color: color),
          ),
        ),
      ],
    );
  }
}
