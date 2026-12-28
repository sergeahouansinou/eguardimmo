import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import 'planche_style.dart';

/// Squelette d'un écran de planche : fond #F6F8F8, [header] fixe, [filters]
/// fixes sous l'en-tête (recherche, puces), [body] défilant et [dock] flottant
/// par-dessus un fondu. Le corps réserve lui-même [PlancheLayout.dockReserve]
/// quand un pied est présent (voir [PlancheScroll]).
class const PlanchePage({
  super.key,
  required final Widget header,
  required final Widget body,
  final Widget? filters,
  final Widget? dock,
  final bool resizeForKeyboard = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final dockBottom = math.max(safeBottom - 10, 16.0);
    return Scaffold(
      backgroundColor: PlancheColors.background,
      resizeToAvoidBottomInset: resizeForKeyboard,
      body: Stack(
        children: [
          PlanchePageScope(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlancheLayout.screenInset,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    ?filters,
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
          ),
          if (dock != null) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 94 + safeBottom,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .72],
                      colors: [
                        EgBrightness.pick(
                          const Color(0x00F6F8F8),
                          const Color(0x00181818),
                        ),
                        PlancheColors.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: PlancheLayout.dockInset,
              right: PlancheLayout.dockInset,
              bottom:
                  dockBottom +
                  (resizeForKeyboard
                      ? 0
                      : MediaQuery.viewInsetsOf(context).bottom),
              child: dock!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Signale que la page porte déjà la marge latérale : les blocs de la planche
/// n'ajoutent alors pas la leur.
class const PlanchePageScope({super.key, required super.child})
    extends InheritedWidget {
  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlanchePageScope>() != null;

  static double sideOf(BuildContext context, double side) =>
      contains(context) ? 0 : side;

  @override
  bool updateShouldNotify(PlanchePageScope oldWidget) => false;
}

/// Corps défilant d'un écran de planche (`.sh-main`) : 16 px de marge latérale
/// (26 px depuis le bord avec la gouttière de la page), 12 px entre blocs,
/// réserve basse pour le pied flottant.
class const PlancheScroll({
  super.key,
  required final List<Widget> children,
  final bool hasDock = false,
  final double gap = PlancheLayout.gap,
  final ScrollController? controller,
  final Future<void> Function()? onRefresh,
  final EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(10, 4, 10, 16),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inner = PlanchePageScope.contains(context)
        ? padding
              .resolve(Directionality.of(context))
              .copyWith(left: 0, right: 0)
        : padding;
    final list = ListView(
      controller: controller,
      padding: inner.add(
        EdgeInsets.only(bottom: hasDock ? PlancheLayout.dockReserve : 0),
      ),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          children[i],
        ],
      ],
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}
