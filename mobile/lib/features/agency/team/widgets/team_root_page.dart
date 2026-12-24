import 'package:flutter/material.dart';

import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_root_header.dart';
import '../../org_ui/ag_style.dart';

/// Écran racine à onglets : en-tête de compte, grand titre et onglets fixes,
/// puis contenu défilant (la planche garde titre et onglets hors du défilement).
class const TeamRootPage({
  super.key,
  required final String title,
  required final Widget tabs,
  required final List<Widget> children,
  required final Future<void> Function() onRefresh,
  final List<Widget> actions = const [],
  final Widget? titleTrailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AgC.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AgRootHeader(actions: actions),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AgLayout.gutter,
                2,
                AgLayout.gutter,
                6,
              ),
              child: AgBigTitle(title: title, trailing: titleTrailing),
            ),
            tabs,
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AgLayout.gutter,
                    12,
                    AgLayout.gutter,
                    24 + safe,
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
}
