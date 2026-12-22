import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_style.dart';

/// Commutateur à segments égaux (`.seg`) : fond neutre, segment choisi blanc
/// cerné d'un filet, zone tactile de 44 px sans agrandir le cadre.
class const PublicSegments({
  super.key,
  required final String label,
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: PublicColors.track,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          spacing: 2,
          children: [
            for (final (index, text) in labels.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: index == selected,
                  label: text,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(index),
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: index == selected
                            ? HomeColors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: index == selected
                            ? Border.all(color: PublicColors.border)
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: index == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: index == selected
                                ? HomeColors.text
                                : HomeColors.text2,
                          ),
                        ),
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
