import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'unit_tile.dart';

class const PropertyUnitsTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final units = context.watch<UnitListViewModel>();
    final data = units.state.dataOrNull;
    Future<void> open(String id) async {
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
      emptyMessage: 'Aucun lot dans ce bien. Ajoutez le premier lot.',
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
        showProperty: false,
        onTap: () => open(row.unit.id),
      ),
    );
  }
}
