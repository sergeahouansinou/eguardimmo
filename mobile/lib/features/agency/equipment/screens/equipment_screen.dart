import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../maintenance/maintenance_route_names.dart';
import '../../maintenance/widgets/maintenance_confirm.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/equipment.dart';
import '../models/equipment_action.dart';
import '../viewmodels/equipment_detail_viewmodel.dart';
import '../widgets/equipment_detail_sections.dart';

Color _color(EquipmentActionTone tone) => switch (tone) {
  EquipmentActionTone.warning => PlancheColors.warnDark,
  EquipmentActionTone.danger => PlancheColors.error,
  EquipmentActionTone.accent => PlancheColors.accent,
};

/// Planche 124 : fiche d'un équipement, localisation, interventions liées et
/// changements d'état.
class const EquipmentScreen({super.key}) extends StatelessWidget {
  Future<void> _run(
    BuildContext context,
    EquipmentDetailViewModel viewModel,
    EquipmentAction action,
  ) async {
    final confirmed = await confirmMaintenance(
      context,
      message: action.message,
      color: _color(action.tone),
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.changeStatus(action.target);
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, 'Statut mis à jour');
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Widget? _dock(
    BuildContext context,
    EquipmentDetailViewModel viewModel,
    Equipment equipment,
  ) {
    if (!canManagePlanning(context)) return null;
    final actions = EquipmentAction.forStatus(equipment.status);
    final primary = actions.first;
    return PlancheDock(
      primary: PlancheDockButton.primary(
        label: primary.label,
        color: _color(primary.tone),
        loading: viewModel.busy,
        onPressed: viewModel.busy
            ? null
            : () => unawaited(_run(context, viewModel, primary)),
      ),
      start: [
        for (final action in actions.skip(1))
          PlancheDockButton.text(
            label: action.label,
            onPressed: viewModel.busy
                ? null
                : () => unawaited(_run(context, viewModel, action)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EquipmentDetailViewModel>();
    final equipment = viewModel.state.dataOrNull?.equipment;
    final dock = equipment == null
        ? null
        : _dock(context, viewModel, equipment);
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail équipement'),
      dock: dock,
      body: PlanningBody<EquipmentDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, detail) => PlancheScroll(
          hasDock: dock != null,
          onRefresh: viewModel.load,
          children: [
            EquipmentSummary(detail.equipment),
            const PlancheSectionHeader(title: 'Informations'),
            EquipmentInfo(detail.equipment),
            const PlancheSectionHeader(title: 'Localisation'),
            EquipmentLocation(detail.equipment),
            if (detail.equipment.notes != null) ...[
              const PlancheSectionHeader(title: 'Notes'),
              PlancheCard(
                child: Text(detail.equipment.notes!, style: PlancheText.t2),
              ),
            ],
            const PlancheSectionHeader(title: 'Interventions liées'),
            EquipmentInterventions(
              interventions: detail.interventions,
              onOpen: (intervention) => unawaited(
                Navigator.pushNamed<Object?>(
                  context,
                  MaintenanceRoutes.journalDetail,
                  arguments: ResourceArgs(intervention.id),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
