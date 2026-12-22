import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';

/// Titre de section 13/18, 14 au-dessus, 26 de haut dont 2 repris sous le
/// titre. Le filet n'existe que devant un bloc blanc (`ruled`) : il disparaît
/// devant une liste, une grille ou un groupe de champs.
class const PaperSectionHead({
  super.key,
  required final String title,
  final bool ruled = true,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 24 / 26,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 26),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (ruled)
                      const SizedBox(
                        width: double.infinity,
                        height: 1,
                        child: ColoredBox(color: HomeColors.line),
                      ),
                    ColoredBox(
                      color: HomeColors.background,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 18 / 13,
                              fontWeight: FontWeight.w600,
                              color: HomeColors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
