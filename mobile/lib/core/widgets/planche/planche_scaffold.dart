import 'package:flutter/material.dart';

import '../../../features/sebook/widgets/detail/detail_top_bar.dart';
import '../../theme/brightness.dart';
import 'planche_dock.dart';
import 'planche_style.dart';

/// Écran « sh-top det » : fond --bg, [DetailHeader] (retour, titre centré,
/// actions à droite), corps défilant à marges de 26 px (10 d'écran + 16 de
/// gouttière), 12 px entre blocs, pied flottant en bas. Avec un `dock`, le
/// corps garde 88 px libres et un dégradé fond le contenu sous le pied.
///
/// `body` remplace `children` quand l'écran gère lui-même son défilement
/// (liste paginée) : il doit alors réserver [PlancheScaffold.bottomSpace].
class const PlancheScaffold({
  super.key,
  required final String title,
  final List<Widget> children = const [],
  final Widget? body,
  final VoidCallback? onBack,
  final List<Widget> actions = const [SizedBox(width: 44)],
  final PlancheDock? dock,
  final double gap = PlancheLayout.gap,
  final ScrollController? controller,
  final Future<void> Function()? onRefresh,
}) extends StatelessWidget {
  /// Espace à laisser sous le contenu : pied flottant éventuel et zone sûre.
  static double bottomSpace(BuildContext context, {required bool hasDock}) =>
      16 +
      (hasDock ? PlancheLayout.dockSpace : 0) +
      MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context).bottom;
    final footer = dock;
    final custom = body;
    Widget scroll = custom ?? _scroll(context, footer != null);
    final refresh = onRefresh;
    if (custom == null && refresh != null) {
      scroll = RefreshIndicator(onRefresh: refresh, child: scroll);
    }
    return Scaffold(
      backgroundColor: PlancheColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailHeader(
              title: title,
              onBack: onBack ?? () => Navigator.of(context).maybePop(),
              actions: actions,
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: scroll),
                  if (footer != null) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 94 + pad,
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
                      left: PlancheLayout.edge,
                      right: PlancheLayout.edge,
                      bottom: pad.clamp(
                        PlancheLayout.dockMinBottom,
                        PlancheLayout.dockMaxBottom,
                      ),
                      child: footer,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scroll(BuildContext context, bool hasDock) {
    return SingleChildScrollView(
      controller: controller,
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        4,
        PlancheLayout.edge,
        bottomSpace(context, hasDock: hasDock),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: children,
      ),
    );
  }
}
