import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../equipment/equipment_route_names.dart';
import '../../maintenance/widgets/maintenance_confirm.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/maintenance_plan.dart';
import '../viewmodels/plan_detail_viewmodel.dart';
import '../widgets/plan_detail_sections.dart';

/// Planche 125 : fiche d'un plan de maintenance, activation et suppression.
class const PlanScreen({super.key}) extends StatelessWidget {
  Future<void> _report(
    BuildContext context,
    Future<WriteResult> pending,
    String success,
  ) async {
    final result = await pending;
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _toggle(
    BuildContext context,
    PlanDetailViewModel viewModel,
    MaintenancePlan plan,
  ) async {
    final confirmed = await confirmMaintenance(
      context,
      message: plan.isActive
          ? 'Désactiver ce plan de maintenance ?'
          : 'Activer ce plan de maintenance ?',
      color: plan.isActive ? PlancheColors.warnDark : PlancheColors.accent,
    );
    if (!confirmed || !context.mounted) return;
    await _report(
      context,
      viewModel.toggle(),
      plan.isActive ? 'Plan désactivé' : 'Plan activé',
    );
  }

  Future<void> _delete(
    BuildContext context,
    PlanDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmMaintenance(
      context,
      message: 'Supprimer définitivement ce plan ?',
      color: PlancheColors.error,
    );
    if (!confirmed || !context.mounted) return;
    await _report(context, viewModel.delete(), 'Plan supprimé');
  }

  Widget? _dock(
    BuildContext context,
    PlanDetailViewModel viewModel,
    MaintenancePlan plan,
  ) {
    if (!canManagePlanning(context) || viewModel.deleted) return null;
    return PlancheDock(
      primary: PlancheDockButton.primary(
        label: plan.isActive ? 'Désactiver le plan' : 'Activer le plan',
        icon: plan.isActive
            ? PlancheIcons.pauseCircle
            : PlancheIcons.playCircle,
        color: plan.isActive ? PlancheColors.warnDark : PlancheColors.accent,
        loading: viewModel.busy,
        onPressed: viewModel.busy
            ? null
            : () => unawaited(_toggle(context, viewModel, plan)),
      ),
      start: [
        PlancheDockButton.text(
          label: 'Supprimer le plan',
          icon: PlancheIcons.trash,
          onPressed: viewModel.busy
              ? null
              : () => unawaited(_delete(context, viewModel)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PlanDetailViewModel>();
    final plan = viewModel.state.dataOrNull;
    final dock = plan == null ? null : _dock(context, viewModel, plan);
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail plan'),
      dock: dock,
      body: viewModel.deleted
          ? PlancheScroll(
              children: [
                PlancheEmpty(
                  title: 'Plan supprimé',
                  message: 'Ce plan ne génère plus d’intervention.',
                  action: PlancheButton(
                    label: 'Retour à la maintenance',
                    expanded: false,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            )
          : PlanningBody<MaintenancePlan>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, plan) => PlancheScroll(
                hasDock: dock != null,
                onRefresh: viewModel.load,
                children: [
                  PlanSummary(plan),
                  const PlancheSectionHeader(title: 'Informations'),
                  PlanInfo(plan),
                  const PlancheSectionHeader(title: 'Équipement'),
                  PlanEquipmentCard(
                    equipment: plan.equipment,
                    onTap: () => unawaited(
                      Navigator.pushNamed<Object?>(
                        context,
                        EquipmentRoutes.detail,
                        arguments: ResourceArgs(plan.equipment.id),
                      ),
                    ),
                  ),
                  const PlancheSectionHeader(title: 'Planification'),
                  PlanSchedule(plan),
                  if (plan.checklist.isNotEmpty) ...[
                    PlancheSectionHeader(
                      title:
                          'Checklist (${plan.doneCount}/${plan.checklist.length})',
                    ),
                    PlanChecklist(plan.checklist),
                  ],
                  if (plan.notes != null) ...[
                    const PlancheSectionHeader(title: 'Notes'),
                    PlancheCard(
                      child: Text(plan.notes!, style: PlancheText.t2),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
