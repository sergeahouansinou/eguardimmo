import 'package:flutter/cupertino.dart';

import 'app_tab.dart';

/// La coquille des onglets : sans animation, elle porte l'onglet affiché pour
/// qu'on puisse en changer sans la recréer (chaque onglet garde son état).
class ShellRoute(
  final ValueNotifier<AppTab> tab,
  final AppSpace space,
  Widget page, {
  super.settings,
}) extends PageRouteBuilder<Object?> {
  this
    : super(
        pageBuilder: (_, _, _) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );

  @override
  void dispose() {
    super.dispose();
    tab.dispose();
  }
}

Route<Object?> slideInRoute(Widget page, RouteSettings settings) =>
    CupertinoPageRoute<Object?>(builder: (_) => page, settings: settings);

/// Feuille basse plein écran : l'écran précédent reste visible sous le voile
/// et un toucher hors de la feuille la ferme.
Route<Object?> sheetRoute(Widget page, RouteSettings settings) =>
    PageRouteBuilder<Object?>(
      settings: settings,
      opaque: false,
      barrierDismissible: true,
      barrierColor: const Color(0x6614202A),
      barrierLabel: 'Fermer',
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: FadeTransition(opacity: animation, child: child),
      ),
    );
