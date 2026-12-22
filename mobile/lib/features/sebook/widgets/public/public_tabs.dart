import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_style.dart';

/// Onglets soulignés (`.tbs`) : hauteur 44, filet inférieur, trait d'accent
/// de 2 px sous l'onglet choisi.
class const PublicTabs({
  super.key,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: PublicColors.headerLine)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (final (index, label) in labels.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: index == selected,
                  label: label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(index),
                    child: SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: index == selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: index == selected
                                  ? HomeColors.text
                                  : HomeColors.muted,
                            ),
                          ),
                          if (index == selected)
                            const Positioned(
                              left: 16,
                              right: 16,
                              bottom: -1,
                              child: SizedBox(
                                height: 2,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: HomeColors.accent,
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
    );
  }
}
