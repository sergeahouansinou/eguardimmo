import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Corps défilant d'un écran de compte chargé depuis l'API : mêmes marges et
/// mêmes 12 px entre blocs que [PlancheScaffold], tirer pour actualiser.
class const AccountScroll({
  super.key,
  required final List<Widget> children,
  final Future<void> Function()? onRefresh,
  final bool hasDock = false,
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
    return refresh == null
        ? scroll
        : RefreshIndicator(onRefresh: refresh, child: scroll);
  }
}
