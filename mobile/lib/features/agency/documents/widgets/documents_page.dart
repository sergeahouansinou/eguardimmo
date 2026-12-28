import 'package:flutter/material.dart';

import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_root_header.dart';
import '../../org_ui/ag_style.dart';
import '../../org_ui/ag_tabs.dart';

// AgTabbedPage n'a pas de zone fixe sous les onglets : d'où cette page.
class const DocumentsPage({
  super.key,
  required final List<Widget> actions,
  required final Widget titleTrailing,
  required final int selectedTab,
  required final ValueChanged<int> onTab,
  required final Future<void> Function() onRefresh,
  required final List<Widget> children,
  final Widget? pinned,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AgC.bg,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          AgRootHeader(actions: actions),
          Padding(
            padding: const EdgeInsets.fromLTRB(AgLayout.gutter, 2, 10, 8),
            child: AgBigTitle(title: 'Documents', trailing: titleTrailing),
          ),
          AgTabs(
            labels: const ['Bibliothèque', 'Certificats'],
            selected: selectedTab,
            onSelected: onTab,
            semanticLabel: 'Sections des documents',
          ),
          if (pinned case final pinned?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AgLayout.gutter,
                10,
                AgLayout.gutter,
                0,
              ),
              child: pinned,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AgLayout.gutter,
                  12,
                  AgLayout.gutter,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: children.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AgLayout.gap),
                itemBuilder: (_, index) => children[index],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
