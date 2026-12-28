import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/agenda_period.dart';
import '../viewmodels/agenda_viewmodel.dart';
import '../widgets/agenda_controls.dart';
import '../widgets/agenda_list.dart';
import '../widgets/planning_support.dart';

class const AgendaScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgendaViewModel>();
    final canManage = canManagePlanning(context);
    return SubPageScaffold(
      title: 'Agenda',
      fallbackRoute: RouteName.agencyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: agendaFiltered(viewModel)
                ? Icons.filter_alt_rounded
                : Icons.filter_alt_outlined,
            tooltip: 'Filtrer l’agenda',
            onPressed: () => showAgendaFilters(context, viewModel),
          ),
          AppIconButton(
            icon: Icons.checklist_rounded,
            tooltip: 'Tâches',
            onPressed: () =>
                Navigator.pushNamed<Object?>(context, RouteName.agencyTasks),
          ),
          if (canManage)
            AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouvel événement',
              onPressed: () async {
                final created = await Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyPlanningEventForm,
                );
                if (created == true) await viewModel.load();
              },
            ),
        ],
      ),
      bottom: UnderlineTabs(
        labels: [for (final scope in AgendaScope.values) scope.label],
        selectedIndex: viewModel.period.scope.index,
        onChanged: (index) => viewModel.setScope(AgendaScope.values[index]),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PeriodBar(viewModel: viewModel),
          Expanded(
            child: RefreshIndicator(
              onRefresh: viewModel.load,
              child: AsyncBody(
                state: viewModel.state,
                onRetry: viewModel.load,
                skeleton: SkeletonKind.list,
                builder: (context, data) => AgendaList(
                  data: data,
                  layer: viewModel.layer,
                  today: viewModel.today,
                  onChanged: viewModel.load,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
