import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../display/property_display_specs.dart';
import '../models/drafts.dart';
import '../models/rights.dart';
import '../viewmodels/properties_list_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../widgets/property_tile.dart';
import '../widgets/rights_notice.dart';
import '../widgets/unit_tile.dart';

class const PropertiesHomeScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<PropertiesHomeScreen> createState() => _PropertiesHomeScreenState();
}

class _PropertiesHomeScreenState() extends State<PropertiesHomeScreen> {
  late int _tab = widget.initialTab;

  Future<void> _reload(BuildContext context) async {
    await Future.wait([
      context.read<PropertiesListViewModel>().load(),
      context.read<UnitListViewModel>().load(),
    ]);
  }

  Future<void> _createProperty() async {
    final properties = context.read<PropertiesListViewModel>();
    final id = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPropertyForm,
      arguments: PropertyFormArgs(
        defaultCountry:
            properties.state.dataOrNull?.items.firstOrNull?.address.country,
      ),
    );
    if (!mounted) return;
    unawaited(_reload(context));
    if (id is String) {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyProperty,
        arguments: ResourceArgs(id),
      );
      if (mounted) unawaited(_reload(context));
    }
  }

  Future<void> _createUnit() async {
    final id = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: const UnitFormArgs(),
    );
    if (!mounted) return;
    unawaited(_reload(context));
    if (id is String) {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyUnit,
        arguments: ResourceArgs(id),
      );
      if (mounted) unawaited(_reload(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = access.state.dataOrNull?.canEditProperties ?? false;
    return SubPageScaffold(
      title: 'Biens et lots',
      fallbackRoute: RouteName.agencyHome,
      action: canWrite
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: _tab == 0 ? 'Nouveau bien' : 'Nouveau lot',
              onPressed: _tab == 0 ? _createProperty : _createUnit,
            )
          : null,
      bottom: UnderlineTabs(
        labels: const ['Biens', 'Lots'],
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RightsNotice(access),
          Expanded(
            child: _tab == 0 ? const _PropertiesTab() : const _UnitsTab(),
          ),
        ],
      ),
    );
  }
}

class const _PropertiesTab() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final properties = context.watch<PropertiesListViewModel>();
    final units = context.watch<UnitListViewModel>();
    final covers = units.state.dataOrNull?.covers ?? const {};
    final listing = properties.state;
    final truncated = listing.dataOrNull?.truncated ?? false;
    void open(String id) async {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyProperty,
        arguments: ResourceArgs(id),
      );
      if (context.mounted) {
        unawaited(properties.load());
        unawaited(units.load());
      }
    }

    return DisplayListView<PropertyRow>(
      controller: context.read<ListDisplayController<PropertyRow>>(),
      state: listing.map(
        (data) => [
          for (final property in data.items)
            PropertyRow(property: property, cover: covers[property.id]),
        ],
      ),
      onRefresh: () async {
        await Future.wait([properties.load(), units.load()]);
      },
      emptyMessage: 'Aucun bien pour le moment.',
      header: [
        if (truncated)
          const InlineMessage(
            message: 'Liste limitée aux premiers biens : utilisez la recherche pour retrouver les autres.',
            tone: PillTone.warning,
          ),
      ],
      itemBuilder: (context, row, mode) => PropertyTile(
        row: row,
        organization: properties.organization,
        mode: mode,
        onTap: () => open(row.property.id),
      ),
    );
  }
}

class const _UnitsTab() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final units = context.watch<UnitListViewModel>();
    final data = units.state.dataOrNull;
    void open(String id) async {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyUnit,
        arguments: ResourceArgs(id),
      );
      if (context.mounted) unawaited(units.load());
    }

    return DisplayListView<UnitRow>(
      controller: context.read<ListDisplayController<UnitRow>>(),
      state: units.state.map((list) => list.rows),
      onRefresh: units.load,
      emptyMessage: 'Aucun lot pour le moment.',
      header: [
        if (data?.truncated ?? false)
          const InlineMessage(
            message: 'Liste limitée aux premiers lots : utilisez la recherche pour retrouver les autres.',
            tone: PillTone.warning,
          ),
        if (data?.occupancyNotice case final notice?)
          InlineMessage(message: notice),
      ],
      itemBuilder: (context, row, mode) => UnitTile(
        row: row,
        organization: units.organization,
        mode: mode,
        onTap: () => open(row.unit.id),
      ),
    );
  }
}
