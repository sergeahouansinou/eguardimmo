import 'package:flutter/material.dart';

import '../../sebook/widgets/detail/detail_top_bar.dart';
import 'space_dock.dart';
import 'space_style.dart';
import 'space_top_bar.dart';

/// Écran racine d'un espace : en-tête, titre à sélecteur facultatif, zones
/// fixes (recherche, puces) puis contenu défilant.
class const SpaceRoot({
  super.key,
  required final String subtitle,
  required final String title,
  required final Widget body,
  final Widget? titleAction,
  final List<Widget> pinned = const [],
  final double progress = 1,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: Column(
        children: [
          SpaceTopBar(subtitle: subtitle, progress: progress),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 2, 26, 8),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpText.title,
                    ),
                  ),
                ),
                ?titleAction,
              ],
            ),
          ),
          ...pinned,
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Écran de détail ou de formulaire : barre à retour, contenu, dock facultatif.
class const SpaceDetail({
  super.key,
  required final String title,
  required final Widget body,
  final SpDock? dock,
  final List<Widget> actions = const [SizedBox(width: 44)],
  final VoidCallback? onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          DetailHeader(
            title: title,
            actions: actions,
            onBack: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: body),
                if (dock != null)
                  Positioned(left: 26, right: 26, bottom: 24, child: dock!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste défilante des écrans : gouttière de 26 px, espacement vertical de 10,
/// rafraîchissement par tirage et pied réservé à la barre flottante.
class const SpScroll({
  super.key,
  required final List<Widget> children,
  final Future<void> Function()? onRefresh,
  final double gap = 10,
  final double bottom = 24,
  final double top = 4,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        26,
        top,
        26,
        bottom + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => SizedBox(height: gap),
      itemBuilder: (_, i) => children[i],
    );
    final refresh = onRefresh;
    if (refresh == null) return list;
    return RefreshIndicator(onRefresh: refresh, child: list);
  }
}
