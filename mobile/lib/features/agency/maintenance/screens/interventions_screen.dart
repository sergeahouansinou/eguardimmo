import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';
import '../models/intervention_list.dart';
import '../viewmodels/interventions_list_viewmodel.dart';
import '../widgets/interventions_list.dart';

Future<void> _openThenReload(
  BuildContext context,
  String route,
  AgencyInterventionsViewModel model,
) async {
  await Navigator.pushNamed<Object?>(context, route);
  await model.load();
}

class const AgencyInterventionsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<AgencyInterventionsViewModel>();
    final counts = model.state.dataOrNull?.tabs;
    return SubPageScaffold(
      title: 'Interventions',
      fallbackRoute: RouteName.agencyMaintenanceHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: Icons.warning_amber_rounded,
            tooltip: 'Urgence',
            color: context.palette.onDangerSoft,
            onPressed: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyEmergency,
            ),
          ),
          AppIconButton(
            icon: Icons.add_rounded,
            tooltip: 'Nouvelle intervention',
            onPressed: () => _openThenReload(
              context,
              RouteName.agencyInterventionNew,
              model,
            ),
          ),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UnderlineTabs(
            labels: [
              for (final tab in InterventionTab.values)
                counts == null ? tab.label : '${tab.label} (${counts.of(tab)})',
            ],
            selectedIndex: InterventionTab.values.indexOf(model.tab),
            onChanged: (index) => model.select(InterventionTab.values[index]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
              vertical: AppSpacing.sm,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: PlancheStatusFilter<InterventionStatus?>(
                options: [
                  const PlancheFilterOption(
                    value: null,
                    label: 'Tous les statuts',
                  ),
                  for (final status in AgencyInterventionsViewModel.statusesOf(
                    model.tab,
                  ))
                    PlancheFilterOption(value: status, label: status.label),
                ],
                selected: model.status,
                isSet: model.status != null,
                onSelected: model.selectStatus,
              ),
            ),
          ),
        ],
      ),
      body: InterventionsList(
        model: model,
        emptyMessage: model.status == null
            ? 'Aucune intervention dans cet onglet.'
            : 'Aucune intervention avec ce statut.',
      ),
    );
  }
}
