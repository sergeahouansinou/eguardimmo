import 'package:flutter/material.dart';

import '../../../core/display/list_display_options.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/app_tab.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/state_message.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import 'agency_menu_registry.dart';
import 'menu_entry.dart';

class const AgencyMenuScreen({
  super.key,
  final List<AgencyMenuDomain> domains = agencyMenuDomains,
}) extends StatefulWidget {
  @override
  State<AgencyMenuScreen> createState() => _AgencyMenuScreenState();
}

class _AgencyMenuScreenState() extends State<AgencyMenuScreen> {
  String _query = '';

  static void open(BuildContext context, String route) {
    if (AppTab.named(route) != null) {
      RouterManager.go(Navigator.of(context), route);
      return;
    }
    Navigator.pushNamed<Object?>(context, route);
  }

  List<AgencyMenuDomain> get _visible {
    final needle = ListDisplaySpec.fold(_query.trim());
    return [
      for (final domain in widget.domains)
        if (domain.entries.isNotEmpty)
          AgencyMenuDomain(
            id: domain.id,
            title: domain.title,
            entries: [
              for (final entry in domain.entries)
                if (needle.isEmpty ||
                    ListDisplaySpec.fold('${entry.title} ${entry.subtitle}')
                        .contains(needle) ||
                    ListDisplaySpec.fold(domain.title).contains(needle))
                  entry,
            ],
          ),
    ].where((domain) => domain.entries.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return SubPageScaffold(
      title: 'Menu',
      fallbackRoute: RouteName.agencyHome,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Rechercher dans le menu',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          if (visible.isEmpty)
            const SizedBox(
              height: 240,
              child: StateMessage(message: 'Aucune entrée ne correspond.'),
            ),
          for (final domain in visible) ...[
            SectionLabel(title: domain.title),
            RuledGroup(
              children: [
                for (final entry in domain.entries)
                  NavTile(
                    icon: entry.icon,
                    title: entry.title,
                    subtitle: entry.subtitle,
                    onTap: () => open(context, entry.route),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.section),
          ],
        ],
      ),
    );
  }
}
