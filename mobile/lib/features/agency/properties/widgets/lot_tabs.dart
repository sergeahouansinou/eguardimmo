import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Onglets du bien : texte centré, filet de 2 px sous l'onglet actif.
class const LotTabs({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Sections du bien',
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AgColors.hairline)),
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
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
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
                          ),
                          if (i == selected)
                            const Positioned(
                              left: 16,
                              right: 16,
                              bottom: 0,
                              child: SizedBox(
                                height: 2,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AgColors.accent,
                                    borderRadius: BorderRadius.all(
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
