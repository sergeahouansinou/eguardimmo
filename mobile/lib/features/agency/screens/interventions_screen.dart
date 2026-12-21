import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/display/display_list_view.dart';
import '../../../core/display/list_display_controller.dart';
import '../../../core/display/list_display_options.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/compact_row.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/agency_intervention.dart';
import '../viewmodels/agency_viewmodels.dart';
import '../widgets/agency_cards.dart';

class const AgencyInterventionsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgencyInterventionsViewModel>();
    final display = context.read<ListDisplayController<AgencyIntervention>>();
    void open(AgencyIntervention item) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyIntervention,
      arguments: ResourceArgs(item.id),
    );
    return SubPageScaffold(
      title: 'Interventions',
      fallbackRoute: RouteName.agencyHome,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final filter in InterventionFilter.values)
                AppChoiceChip(
                  label: filter.label,
                  selected: filter == viewModel.filter,
                  onSelected: () => viewModel.select(filter),
                ),
            ],
          ),
        ),
      ),
      body: DisplayListView<AgencyIntervention>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: 'Aucune intervention ne correspond à ce filtre.',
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
      ),
    );
  }
}
