import 'package:flutter/material.dart';

import 'planche_frame.dart';
import 'planche_style.dart';

class const _GroupScope({required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_GroupScope oldWidget) => false;
}

/// Formulaire groupé `.fset` : un cadre blanc, un filet entre chaque champ.
/// Les [PlancheField] et [PlancheSelectField] qu'il contient se dessinent en
/// ligne libellé / valeur (libellé de 122 px) au lieu de libellé au-dessus.
class const PlancheFieldGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  /// Vrai quand [context] se trouve dans un [PlancheFieldGroup].
  static bool contains(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_GroupScope>() != null;

  @override
  Widget build(BuildContext context) {
    return _GroupScope(
      child: PlancheFrame(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const ExcludeSemantics(
                  child: SizedBox(
                    height: 1,
                    child: ColoredBox(color: PlancheColors.line),
                  ),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
