import 'package:flutter/material.dart';

import 'ag_page.dart';
import 'ag_root_header.dart';
import 'ag_style.dart';
import 'ag_tabs.dart';

/// Écran racine à onglets : en-tête de compte, grand titre (avec select de
/// statut), onglets fixes, puis contenu qui défile. [onRefresh] active le
/// tirer pour actualiser.
class const AgTabbedPage({
  super.key,
  required final String title,
  required final List<String> tabs,
  required final int selectedTab,
  required final ValueChanged<int> onTab,
  required final String tabsLabel,
  required final List<Widget> children,
  final List<Widget> actions = const [],
  final Widget? titleTrailing,
  final Future<void> Function()? onRefresh,
  final ScrollController? controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    final list = ListView.separated(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AgLayout.gutter,
        12,
        AgLayout.gutter,
        16 + safe,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: AgLayout.gap),
      itemBuilder: (_, index) => children[index],
    );
    return Scaffold(
      backgroundColor: AgC.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AgRootHeader(actions: actions),
            Padding(
              padding: const EdgeInsets.fromLTRB(AgLayout.gutter, 2, 16, 8),
              child: AgBigTitle(title: title, trailing: titleTrailing),
            ),
            AgTabs(
              labels: tabs,
              selected: selectedTab,
              onSelected: onTab,
              semanticLabel: tabsLabel,
            ),
            Expanded(
              child: onRefresh == null
                  ? list
                  : RefreshIndicator(onRefresh: onRefresh!, child: list),
            ),
          ],
        ),
      ),
    );
  }
}
