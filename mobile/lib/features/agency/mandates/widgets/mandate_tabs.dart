import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';

/// Onglets défilants de la fiche (.tbs.sc) : filet continu, soulignement
/// d'accent sous l'onglet choisi, débordant de 10 px sur la gouttière.
class const MandateTabs({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: LayoutBuilder(
      builder: (context, box) => OverflowBox(
        minWidth: box.maxWidth + 20,
        maxWidth: box.maxWidth + 20,
        minHeight: 46,
        maxHeight: 46,
        child: Semantics(
          container: true,
          label: 'Sections du mandat',
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: EgBrightness.pick(
                    const Color(0xFFDDE4E5),
                    EgTokens.darkBorderDefault,
                  ),
                ),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    _Tab(
                      label: labels[i],
                      selected: i == selected,
                      onTap: () => onSelected(i),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Tab({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 45,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? KitColors.text : KitColors.muted,
                ),
              ),
            ),
            if (selected)
              Positioned(
                left: 10,
                right: 10,
                bottom: 0,
                height: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: KitColors.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
