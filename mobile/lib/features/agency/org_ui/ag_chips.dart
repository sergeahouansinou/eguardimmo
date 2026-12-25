import 'package:flutter/material.dart';

import 'ag_style.dart';

enum AgChipTone() {
  accent,
  warn,
  error;

  Color get text => switch (this) {
    accent => AgC.accentDark,
    warn => AgC.warn,
    error => AgC.error,
  };

  Color get border => switch (this) {
    accent => AgC.accent,
    warn => AgC.accent,
    error => AgC.error,
  };

  Color get fill => switch (this) {
    accent => AgC.selected,
    warn => AgC.selected,
    error => AgC.card,
  };
}

/// Puce de filtre (`.chip`) : pilule de 30 px dans une zone tactile de 44 px,
/// cerclée de teal et teintée quand elle est choisie.
class const AgChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
  final AgChipTone tone = AgChipTone.accent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final idleText = switch (tone) {
      AgChipTone.accent => AgC.text2,
      AgChipTone.warn => AgC.warn,
      AgChipTone.error => AgC.error,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? tone.fill : AgC.card,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: selected ? tone.border : AgC.box),
              ),
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? tone.text : idleText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rangée de puces qui défile à l'horizontale (`.fb`).
class const AgChipRow({super.key, required final List<Widget> chips})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(spacing: 6, children: chips),
    );
  }
}

/// Puces qui passent à la ligne (`.rw`), pour les choix d'une feuille.
class const AgChipWrap({super.key, required final List<Widget> chips})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 0, children: chips);
}
