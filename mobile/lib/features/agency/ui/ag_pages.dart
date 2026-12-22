import 'package:flutter/material.dart';

import 'ag_dock.dart';
import 'ag_headers.dart';
import 'ag_style.dart';

/// Écran racine : en-tête d'agence, grand titre puis contenu défilant avec la
/// réserve de la barre d'onglets flottante.
class const AgRootPage({
  super.key,
  required final String title,
  required final List<Widget> children,
  final List<Widget> actions = const [],
  final Widget? titleTrailing,
  final Future<void> Function()? onRefresh,
  final ScrollController? controller,
  final Widget? dock,
}) extends StatelessWidget {
  static const tabsReserve = 84.0;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        16 + (dock == null ? tabsReserve : AgDock.reserve),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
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
        for (final child in children)
          Padding(padding: const EdgeInsets.only(top: 12), child: child),
      ],
    );
    return Scaffold(
      backgroundColor: AgColors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                AgRootHeader(actions: actions),
                Expanded(
                  child: switch (onRefresh) {
                    final refresh? => RefreshIndicator(
                      onRefresh: refresh,
                      child: list,
                    ),
                    null => list,
                  },
                ),
              ],
            ),
            if (dock != null)
              Positioned(left: 0, right: 0, bottom: 0, child: dock!),
          ],
        ),
      ),
    );
  }
}

/// Écran secondaire : barre de titre centrée, corps libre et pied flottant
/// optionnel (le corps réserve la place du pied).
class const AgSubPage({
  super.key,
  required final String title,
  required final Widget body,
  final List<Widget> actions = const [],
  final Widget? dock,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AgColors.background,
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      bottom: false,
      child: Stack(
        children: [
          Column(
            children: [
              AgSubHeader(title: title, actions: actions),
              Expanded(child: body),
            ],
          ),
          if (dock != null)
            Positioned(left: 0, right: 0, bottom: 0, child: dock!),
        ],
      ),
    ),
  );

  static Widget list({
    required List<Widget> children,
    bool withDock = false,
    double top = 14,
    double spacing = 12,
    Future<void> Function()? onRefresh,
    ScrollController? controller,
  }) {
    final view = ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        top,
        16,
        16 + (withDock ? AgDock.reserve : 0),
      ),
      children: [
        for (var i = 0; i < children.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : spacing),
            child: children[i],
          ),
      ],
    );
    return onRefresh == null
        ? view
        : RefreshIndicator(onRefresh: onRefresh, child: view);
  }
}
