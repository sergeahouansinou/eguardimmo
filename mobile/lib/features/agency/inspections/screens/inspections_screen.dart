import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../inspections_route_names.dart';
import '../models/inspection.dart';
import '../models/inspection_row.dart';
import '../viewmodels/inspections_viewmodel.dart';
import '../widgets/inspection_list_header.dart';
import '../widgets/inspection_row_card.dart';

/// Planches 104 et 105 : états des lieux d'entrée (check-in) ou de sortie
/// (check-out), filtrés par statut.
class const InspectionsScreen({
  super.key,
  required final InspectionKind kind,
  final String? leaseId,
}) extends StatelessWidget {
  bool get _entry => kind == InspectionKind.entry;

  Future<void> _add(
    BuildContext context,
    InspectionsViewModel viewModel,
  ) async {
    final created = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyInspectionNew,
      arguments: InspectionFormArgs(kind: kind, leaseId: leaseId),
    );
    if (created == true) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionsViewModel>();
    final canManage = canManagePlanning(context);
    return PlanchePage(
      header: InspectionListHeader(
        addTooltip: _entry
            ? 'Nouvel état des lieux'
            : 'Nouvel état des lieux de sortie',
        onAdd: canManage ? () => _add(context, viewModel) : null,
        onConfig: canManage
            ? () =>
                  Navigator.pushNamed<Object?>(context, InspectionRoutes.config)
            : null,
      ),
      filters: PlancheBigTitle(
        title: _entry ? 'Check-in' : 'Check-out',
        trailing: PlancheStatusFilter<InspectionStatus?>(
          options: _options(viewModel.state.dataOrNull ?? const []),
          selected: viewModel.status,
          isSet: viewModel.status != null,
          onSelected: viewModel.selectStatus,
        ),
      ),
      body: PlanningBody<List<InspectionRow>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, rows) {
          final visible = viewModel.visible(rows);
          return PlancheScroll(
            onRefresh: viewModel.load,
            children: [
              if (visible.isEmpty)
                PlancheEmpty(
                  title: 'Aucun état des lieux trouvé',
                  message:
                      'Changez de filtre ou créez un état des lieux '
                      '${_entry ? 'd’entrée' : 'de sortie'}.',
                  icon: PlancheIcons.document,
                )
              else
                PlancheRegister(
                  children: [
                    for (final row in visible)
                      InspectionRowCard(
                        row,
                        onTap: () => Navigator.pushNamed<Object?>(
                          context,
                          RouteName.agencyInspection,
                          arguments: ResourceArgs(row.id),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  List<PlancheFilterOption<InspectionStatus?>> _options(
    List<InspectionRow> rows,
  ) => [
    PlancheFilterOption(value: null, label: 'Tous', count: rows.length),
    for (final (status, label) in [
      (InspectionStatus.inProgress, 'En cours'),
      (InspectionStatus.recorded, 'Enregistrés'),
      (InspectionStatus.published, 'Publiés'),
    ])
      PlancheFilterOption(
        value: status,
        label: label,
        count: rows.where((row) => row.status == status).length,
      ),
  ];
}
