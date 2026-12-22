import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/routes/route_args.dart';
import '../../equipment/equipment_route_names.dart';
import '../../maintenance_plans/maintenance_plans_route_names.dart';
import '../../shared/planche/planche.dart';
import '../maintenance_route_names.dart';
import '../models/maintenance_board.dart';
import '../viewmodels/maintenance_board_viewmodel.dart';
import 'maintenance_board_cards.dart';

/// Liste de l'onglet courant : cartes du registre ou message centré. Chaque
/// ligne ouvre sa fiche puis le tableau est relu au retour.
class const MaintenanceBoardList({
  super.key,
  required final MaintenanceBoardViewModel viewModel,
  required final MaintenanceBoard board,
  required final DateTime now,
}) extends StatelessWidget {
  Future<void> _open(BuildContext context, String route, String id) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: ResourceArgs(id),
    );
    if (context.mounted) unawaited(viewModel.load());
  }

  @override
  Widget build(BuildContext context) {
    final cards = switch (viewModel.tab) {
      BoardTab.journal => [
        for (final intervention in viewModel.visibleJournal(board, now))
          JournalCard(
            intervention: intervention,
            nature: board.natures[intervention.natureTermId] ?? 'Autre',
            overdue: isOverdue(intervention, now),
            onTap: () => unawaited(
              _open(context, MaintenanceRoutes.journalDetail, intervention.id),
            ),
          ),
      ],
      BoardTab.equipment => [
        for (final equipment in viewModel.visibleEquipment(board))
          EquipmentCard(
            equipment: equipment,
            onTap: () =>
                unawaited(_open(context, EquipmentRoutes.detail, equipment.id)),
          ),
      ],
      BoardTab.plans => [
        for (final plan in viewModel.visiblePlans(board))
          PlanCard(
            plan: plan,
            onTap: () => unawaited(
              _open(context, MaintenancePlanRoutes.detail, plan.id),
            ),
          ),
      ],
    };
    if (cards.isEmpty) {
      return PlancheEmpty(
        title: switch (viewModel.tab) {
          BoardTab.journal => 'Aucune intervention trouvée',
          BoardTab.equipment => 'Aucun équipement trouvé',
          BoardTab.plans => 'Aucun plan trouvé',
        },
        message: 'Changez de filtre ou ajoutez un élément.',
      );
    }
    return PlancheRegister(children: cards);
  }
}
