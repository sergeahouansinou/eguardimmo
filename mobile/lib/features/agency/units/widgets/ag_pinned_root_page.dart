import 'package:flutter/material.dart';

import '../../ui/ag_headers.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_style.dart';

/// Écran racine dont le titre et [pinned] restent en place ; seul
/// [children] défile.
class const AgPinnedRootPage({
  super.key,
  required final String title,
  required final Widget pinned,
  required final List<Widget> children,
  final List<Widget> actions = const [],
  final Widget? titleTrailing,
  required final Future<void> Function() onRefresh,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AgColors.background,
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgRootHeader(actions: actions),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: AgText.big),
                  ),
                ),
                ?titleTrailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
            child: pinned,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  10,
                  0,
                  10,
                  16 + AgRootPage.tabsReserve,
                ),
                children: [
                  for (final child in children)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      child: child,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
