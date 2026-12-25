import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_style.dart';

/// Onglets de l'écran : texte centré, filet de 2 px sous l'onglet actif.
class const StockTabs({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  static Color get _line =>
      EgBrightness.pick(const Color(0xFFDDE4E5), EgTokens.darkBorderDefault);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Sections du stock',
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  label: labels[i],
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onSelected(i),
                    child: SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.of(
                              14,
                              20,
                              weight: i == selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: i == selected
                                  ? AgColors.text
                                  : AgColors.muted,
                            ),
                          ),
                          if (i == selected)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 0,
                              child: SizedBox(
                                height: 2,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AgColors.accent,
                                    borderRadius: const BorderRadius.all(
                                      Radius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
