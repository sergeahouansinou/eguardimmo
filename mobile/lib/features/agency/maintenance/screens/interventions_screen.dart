import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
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
          AppButton(
            label: 'Urgence',
            style: AppButtonStyle.ghost,
            onPressed: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.agencyEmergency,
            ),
          ),
          AppButton(
            label: 'Nouvelle',
            style: AppButtonStyle.ghost,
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
            child: ChipRow(
              children: [
                AppChoiceChip(
                  label: 'Tous les statuts',
                  selected: model.status == null,
                  onSelected: () => model.selectStatus(null),
                ),
                for (final status in AgencyInterventionsViewModel.statusesOf(
                  model.tab,
                ))
                  AppChoiceChip(
                    label: status.label,
                    selected: model.status == status,
                    onSelected: () => model.selectStatus(status),
                  ),
              ],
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
