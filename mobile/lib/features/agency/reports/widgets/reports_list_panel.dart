import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/management_report.dart';
import '../viewmodels/reports_list_viewmodel.dart';
import 'report_rows.dart';

class const ReportsListPanel({super.key, required final VoidCallback onShowDue})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReportsListViewModel>();
    final display = context.read<ListDisplayController<ManagementReport>>();
    final year = context.read<AppClock>().now().year;
    final due = viewModel.state.dataOrNull?.due;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            0,
          ),
          child: ChipRow(
            children: [
              AppChoiceChip(
                label: 'Toutes les années',
                selected: viewModel.year == null,
                onSelected: () => viewModel.selectYear(null),
              ),
              for (final value in [year, year - 1])
                AppChoiceChip(
                  label: '$value',
                  selected: viewModel.year == value,
                  onSelected: () => viewModel.selectYear(value),
                ),
            ],
          ),
        ),
        if (due != null && due.mandants.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              0,
            ),
            child: InkWell(
              onTap: onShowDue,
              child: InlineMessage(
                tone: PillTone.warning,
                message:
                    '${due.mandants.length} mandant${due.mandants.length > 1 ? 's' : ''} sans compte rendu pour la dernière période échue. Voir « À produire ».',
              ),
            ),
          ),
        Expanded(
          child: DisplayListView<ManagementReport>(
            controller: display,
            state: viewModel.state.map((list) => list.reports),
            onRefresh: viewModel.load,
            emptyMessage: 'Aucun compte rendu de gestion. Créez-en un depuis « À produire » ou avec « Nouveau compte rendu ».',
            noMatchMessage: 'Aucun compte rendu ne correspond à ces critères.',
            itemBuilder: (context, report, mode) => ReportListItem(
              report: report,
              mode: mode,
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyReport,
                arguments: ResourceArgs(report.id),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
