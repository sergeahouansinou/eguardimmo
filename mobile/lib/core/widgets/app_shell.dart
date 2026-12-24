import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/spaces/widgets/more_drawer.dart';
import '../routes/app_tab.dart';
import '../theme/app_palette.dart';
import 'tab_bar/shell_tab_bar.dart';
import 'tab_bar/tab_item.dart';

/// Navigation basse des onglets d'un espace. Un onglet n'est construit qu'à
/// sa première visite à l'écran, puis garde son état (pile indexée).
class const AppShell({
  super.key,
  required final ValueNotifier<AppTab> tab,
  required final AppSpace space,
  required final Widget Function(AppTab tab) pageFor,
}) extends StatefulWidget {
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState() extends State<AppShell> {
  final _visited = <AppTab, Widget>{};
  int _barEpoch = 0;

  Future<void> _openMenu(AppTab current) async {
    await showMoreDrawer(context, current: current);
    if (mounted) setState(() => _barEpoch++);
  }

  Widget _floatingShell(BuildContext context, Widget pages, AppTab selected) {
    final tabs = widget.space.tabs;
    final shown = tabs.contains(selected)
        ? selected
        : tabs.firstWhere((tab) => tab.opensMenu, orElse: () => AppTab.account);
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom > 0;
    final reserve = keyboard ? 0.0 : ShellTabBar.reserve(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(bottom: reserve),
                viewPadding: media.viewPadding.copyWith(bottom: reserve),
              ),
              child: pages,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Visibility(
              visible: !keyboard,
              maintainState: true,
              child: ShellTabBar(
                key: ValueKey(_barEpoch),
                items: [
                  for (final tab in tabs)
                    TabItem(
                      icon: tab.icon,
                      activeIcon: tab.selectedIcon,
                      label: tab.label,
                    ),
                ],
                index: tabs.indexOf(shown),
                onChanged: (index) {
                  final tab = tabs[index];
                  if (tab.opensMenu) {
                    unawaited(_openMenu(selected));
                  } else {
                    widget.tab.value = tab;
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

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
        final all = widget.space.all;
        final floating = widget.space != AppSpace.agency;
        final pages = IndexedStack(
          index: all.indexOf(selected),
          children: [
            for (final tab in all)
              TickerMode(
                enabled: tab == selected,
                child: _visited[tab] ?? const SizedBox.shrink(),
              ),
          ],
        );
        if (floating) return _floatingShell(context, pages, selected);
        return Scaffold(
          body: pages,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: NavigationBar(
              selectedIndex: widget.space.tabs.indexOf(selected),
              backgroundColor: p.navBackground,
              surfaceTintColor: Colors.transparent,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (index) =>
                  widget.tab.value = widget.space.tabs[index],
              destinations: [
                for (final tab in widget.space.tabs)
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
