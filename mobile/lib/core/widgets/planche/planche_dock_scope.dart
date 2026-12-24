import 'package:flutter/widgets.dart';

/// Contexte posé par [PlancheDock] : les boutons y adaptent leur rendu
/// (actions texte empilées, bouton désactivé grisé, police réduite).
class const PlancheDockScope({
  super.key,
  required final bool compact,
  required final bool soloGhost,
  required super.child,
}) extends InheritedWidget {
  static PlancheDockScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlancheDockScope>();

  @override
  bool updateShouldNotify(PlancheDockScope oldWidget) =>
      compact != oldWidget.compact || soloGhost != oldWidget.soloGhost;
}
