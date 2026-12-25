import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_style.dart';

/// Cadre « Registre » : un seul cadre blanc, un filet fin entre les lignes.
class const AgRegistre({
  super.key,
  required final List<Widget> children,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(AgLayout.radius),
      border: Border.all(color: AgColors.control),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AgLayout.radius - 1),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const AgHairline(),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

class const AgHairline({super.key, Color? color}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgColors.hairline;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, child: ColoredBox(color: color));
}

/// Titre de section : intitulé, filet qui remplit l'espace, valeur à droite.
class const AgSectionTitle({
  super.key,
  required final String title,
  final Widget? trailing,
  final bool rule = true,
  final EdgeInsetsGeometry margin = const EdgeInsets.only(top: 14),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 26),
      child: Row(
        spacing: 12,
        children: [
          Semantics(header: true, child: Text(title, style: AgText.section)),
          Expanded(child: rule ? const AgHairline() : const SizedBox.shrink()),
          ?trailing,
        ],
      ),
    ),
  );
}

enum AgTone() {
  neutral,
  strong,
  ok,
  info,
  warning,
  error;

  Color get color => switch (this) {
    neutral => AgColors.muted,
    strong => AgColors.text,
    ok => AgColors.successDark,
    info => AgColors.accentDark,
    warning => AgColors.warningDark,
    error => AgColors.error,
  };
}

/// Statuts d'une ligne en texte coloré séparés par un point médian.
class const AgStatusLine({
  super.key,
  required final List<(String, AgTone)> items,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (var i = 0; i < items.length; i++)
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            if (i > 0)
              Text(
                '·',
                style: AgText.of(
                  12,
                  16,
                  weight: FontWeight.w600,
                  color: AgColors.faint,
                ),
              ),
            Text(
              items[i].$1,
              style: AgText.of(
                12,
                16,
                weight: FontWeight.w600,
                color: items[i].$2.color,
              ),
            ),
          ],
        ),
    ],
  );
}

/// Liste vide : pastille teintée, titre et phrase d'aide, centrés sans cadre.
class const AgEmpty({
  super.key,
  required final String title,
  required final IconData icon,
  final String? message,
  Color? tint,
  Color? ink,
}) extends StatelessWidget {
  final Color? _tint = tint;
  Color get tint =>
      _tint ??
      EgBrightness.pick(const Color(0xFFF1F9FB), EgTokens.darkActionSubtle);

  final Color? _ink = ink;
  Color get ink => _ink ?? AgColors.accent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 72,
          height: 72,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          child: Icon(icon, size: 32, color: ink),
        ),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AgText.of(15, 20, weight: FontWeight.w600),
        ),
        if (message != null)
          Text(
            message!,
            textAlign: TextAlign.center,
            style: AgText.of(13, 18, color: AgColors.text2),
          ),
      ],
    ),
  );
}
