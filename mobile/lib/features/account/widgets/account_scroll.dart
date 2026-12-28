import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Corps défilant d'un écran de compte chargé depuis l'API : mêmes marges et
/// mêmes 12 px entre blocs que [PlancheScaffold], tirer pour actualiser.
/// [pinned] reste en tête, hors du défilement.
class const AccountScroll({
  super.key,
  required final List<Widget> children,
  final Future<void> Function()? onRefresh,
  final bool hasDock = false,
  final Widget? pinned,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    final scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        4,
        PlancheLayout.edge,
        PlancheScaffold.bottomSpace(context, hasDock: hasDock),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PlancheLayout.gap,
        children: children,
      ),
    );
    final content = refresh == null
        ? scroll
        : RefreshIndicator(onRefresh: refresh, child: scroll);
    final head = pinned;
    if (head == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PlancheLayout.edge,
            4,
            PlancheLayout.edge,
            8,
          ),
          child: head,
        ),
        Expanded(child: content),
      ],
    );
  }
}
