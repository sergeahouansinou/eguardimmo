import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../models/agency_intervention.dart';
import '../../widgets/agency_cards.dart';
import '../viewmodels/interventions_list_viewmodel.dart';

class const InterventionsList({
  super.key,
  required final AgencyInterventionsViewModel model,
  required final String emptyMessage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final display = context.read<ListDisplayController<AgencyIntervention>>();
    Future<void> open(AgencyIntervention item) async {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyIntervention,
        arguments: ResourceArgs(item.id),
      );
      await model.load();
    }

    return DisplayListView<AgencyIntervention>(
      controller: display,
      state: model.state.map((page) => page.items),
      onRefresh: model.load,
      emptyMessage: emptyMessage,
      itemBuilder: (context, item, mode) => switch (mode) {
        DisplayMode.compact => CompactRow(
          title: item.title,
          subtitle: '${item.status.label} · ${item.unitLabel}',
          trailing: item.priority == InterventionPriority.urgent
              ? 'Urgente'
              : null,
          trailingColor: context.palette.onDangerSoft,
          onTap: () => open(item),
        ),
        _ => InterventionCard(intervention: item, onTap: () => open(item)),
      },
    );
  }
}
