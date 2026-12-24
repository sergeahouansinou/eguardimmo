import 'dart:ui';

import 'package:flutter/material.dart';

import 'planche_dock_scope.dart';
import 'planche_ghost_button.dart';
import 'planche_style.dart';

/// Pied flottant `.dock` : verre blanc (72 %), rayon 25, une seule action
/// pleine au centre. L'ordre reproduit le CSS : `note` (11 px) puis `leading`
/// à gauche, `primary` qui occupe le reste, `trailing` à droite (refus, action
/// destructive). Un seul enfant : plus de cadre. Les [PlancheGhostButton] et
/// [PlancheTextButton] placés ici se dessinent en actions empilées.
class const PlancheDock({
  super.key,
  final Widget? primary,
  final List<Widget> leading = const [],
  final List<Widget> trailing = const [],
  final String? note,
  final bool noteIsError = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final main = primary;
    final hint = note;
    final secondary = leading.length + trailing.length;
    final count = secondary + (main == null ? 0 : 1) + (hint == null ? 0 : 1);
    final single = count == 1;
    final soloGhost =
        single && main == null && hint == null && _isGhost(leading, trailing);
    final children = <Widget>[
      if (hint != null)
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 10),
              child: Text(
                hint,
                style: PlancheText.t3.copyWith(
                  color: noteIsError
                      ? PlancheColors.error
                      : PlancheColors.muted,
                ),
              ),
            ),
          ),
        ),
      for (final action in leading) _slot(action),
      ?(main == null ? null : Expanded(child: main)),
      for (final action in trailing) _slot(action),
    ];
    final row = PlancheDockScope(
      compact: secondary >= 2,
      soloGhost: soloGhost,
      child: Row(
        spacing: 2,
        children: soloGhost
            ? [Expanded(child: leading.firstOrNull ?? trailing.first)]
            : children,
      ),
    );
    if (single) return row;
    final shape = BorderRadius.circular(25);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            color: PlancheColors.dockBase,
            border: Border.all(color: PlancheColors.dockBorder),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [PlancheColors.dockTop, PlancheColors.dockBottom],
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(padding: const EdgeInsets.all(2), child: row),
          ),
        ),
      ),
    );
  }

  static bool _isGhost(List<Widget> leading, List<Widget> trailing) =>
      (leading.firstOrNull ?? trailing.firstOrNull) is PlancheGhostButton;

  static Widget _slot(Widget action) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 64, maxWidth: 92),
    child: action,
  );
}
