import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import 'ag_buttons.dart';
import 'ag_style.dart';

/// Pied flottant en verre : actions texte de part et d'autre, bouton principal
/// au centre. Un seul bouton : pilule de 50 px sans verre.
class const AgDock({
  super.key,
  required final AgButton primary,
  final List<Widget> leading = const [],
  final List<Widget> trailing = const [],
  final Widget? note,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final alone = leading.isEmpty && trailing.isEmpty && note == null;
    if (alone) {
      return SizedBox(
        height: 50,
        child: AgButton(
          label: primary.label,
          onPressed: primary.onPressed,
          danger: primary.danger,
          busy: primary.busy,
          icon: primary.icon,
          height: 50,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: EgBrightness.pick(
                const Color(0x1F14202A),
                const Color(0x1FFFFFFF),
              ),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                EgBrightness.pick(
                  const Color(0xB8FFFFFF),
                  const Color(0xB81F1F1F),
                ),
                EgBrightness.pick(
                  const Color(0x80FFFFFF),
                  const Color(0x801F1F1F),
                ),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: LayoutBuilder(
              builder: (context, box) {
                final sides = leading.length + trailing.length;
                final sideMax = sides == 0 ? 0.0 : box.maxWidth * 0.5 / sides;
                return Row(
                  spacing: 2,
                  children: [
                    if (note case final note?)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: box.maxWidth * 0.4,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12, right: 4),
                          child: DefaultTextStyle.merge(
                            style: AgText.tiny,
                            child: note,
                          ),
                        ),
                      ),
                    for (final w in leading)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: sideMax),
                        child: w,
                      ),
                    Expanded(child: primary),
                    for (final w in trailing)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: sideMax),
                        child: w,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
