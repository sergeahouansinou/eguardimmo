import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/maintenance_new.dart';
import '../viewmodels/maintenance_new_viewmodel.dart';
import '../widgets/maintenance_new_forms.dart';

/// Planche 126 : ajout d'une intervention, d'un équipement ou d'un plan.
class const MaintenanceNewScreen({super.key}) extends StatelessWidget {
  Future<void> _submit(
    BuildContext context,
    MaintenanceNewViewModel viewModel,
  ) async {
    final kind = viewModel.kind;
    final result = await viewModel.submit();
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, kind.done);
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  String _cta(NewKind kind) => switch (kind) {
    NewKind.intervention => 'Créer l’intervention',
    NewKind.equipment => 'Créer l’équipement',
    NewKind.plan => 'Créer le plan',
  };

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MaintenanceNewViewModel>();
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Ajouter à la maintenance'),
      dock: PlancheDock(
        primary: PlancheDockButton.primary(
          label: _cta(viewModel.kind),
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(context, viewModel),
        ),
      ),
      body: PlanningBody<MaintenanceReferences>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, references) => PlancheScroll(
          hasDock: true,
          children: [
            PlancheSegments<NewKind>(
              options: [for (final kind in NewKind.values) (kind, kind.label)],
              selected: viewModel.kind,
              onSelected: viewModel.selectKind,
              semanticLabel: 'Type d’élément',
            ),
            KeyedSubtree(
              key: ValueKey(viewModel.kind),
              child: PlancheFieldGroup(
                children: switch (viewModel.kind) {
                  NewKind.intervention => interventionFields(
                    context,
                    viewModel,
                    references,
                  ),
                  NewKind.equipment => equipmentFields(
                    context,
                    viewModel,
                    references,
                  ),
                  NewKind.plan => planFields(context, viewModel, references),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
