import 'package:flutter/material.dart';

import '../routes/app_tab.dart';
import '../theme/app_palette.dart';

/// Navigation basse des onglets d'un espace. Un onglet n'est construit qu'à
/// sa première visite à l'écran, puis garde son état (pile indexée).
class const AppShell({
  super.key,
  required final ValueNotifier<AppTab> tab,
  required final List<AppTab> tabs,
  required final Widget Function(AppTab tab) pageFor,
}) extends StatefulWidget {
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState() extends State<AppShell> {
  final _visited = <AppTab, Widget>{};

  @override
  Widget build(BuildContext context) {
    final onScreen = ModalRoute.isCurrentOf(context) ?? true;
    return ValueListenableBuilder<AppTab>(
      valueListenable: widget.tab,
      builder: (context, selected, _) {
        if (onScreen) {
          _visited.putIfAbsent(selected, () => widget.pageFor(selected));
        }
        final p = context.palette;
        return Scaffold(
          body: IndexedStack(
            index: widget.tabs.indexOf(selected),
            children: [
              for (final tab in widget.tabs)
                TickerMode(
                  enabled: tab == selected,
                  child: _visited[tab] ?? const SizedBox.shrink(),
                ),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: NavigationBar(
              selectedIndex: widget.tabs.indexOf(selected),
              backgroundColor: p.navBackground,
              surfaceTintColor: Colors.transparent,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (index) =>
                  widget.tab.value = widget.tabs[index],
              destinations: [
                for (final tab in widget.tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon, color: p.link),
                    label: tab.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
