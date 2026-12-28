import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/display/display_list_view.dart';
import '../../../../../../core/display/list_display_controller.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/exercise.dart';
import '../viewmodels/exercises_viewmodel.dart';
import '../widgets/regularization_tiles.dart';
import '../widgets/select_field.dart';

class const ExercisesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExercisesViewModel>();
    final display = context.read<ListDisplayController<Exercise>>();
    final choices = context.chargesChoices;
    final permissions = context.chargesPermissions;
    return SubPageScaffold(
      title: 'Exercices de régularisation',
      fallbackRoute: MoneyRoutes.exercises,
      action: permissions.write
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Ajouter un exercice',
              onPressed: () async {
                await Navigator.pushNamed<Object?>(
                  context,
                  ChargesRoutes.exerciseNew,
                );
                if (context.mounted) await viewModel.load();
              },
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Links(),
                _Filters(viewModel: viewModel, choices: choices),
              ],
            ),
          ),
          Expanded(
            child: DisplayListView<Exercise>(
              controller: display,
              state: viewModel.state,
              onRefresh: viewModel.load,
              emptyMessage:
                  'Aucun exercice de régularisation pour ces critères.',
              itemBuilder: (context, exercise, mode) =>
                  exerciseTile(context, exercise, choices, mode, () async {
                    await Navigator.pushNamed<Object?>(
                      context,
                      ChargesRoutes.exercise,
                      arguments: ResourceArgs(exercise.id),
                    );
                    if (context.mounted) await viewModel.load();
                  }),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Links() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      AppButton(
        label: 'Clés de répartition',
        style: AppButtonStyle.outline,
        onPressed: () =>
            Navigator.pushNamed<Object?>(context, ChargesRoutes.keys),
      ),
    ],
  );
}

class const _Filters({
  required final ExercisesViewModel viewModel,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (choices case final choices? when choices.properties.length > 1)
          SelectField<String>(
            label: 'Bien',
            value: viewModel.propertyId,
            emptyLabel: 'Tous les biens',
            options: [for (final p in choices.properties) (p.id, p.name)],
            onChanged: viewModel.selectProperty,
          ),
        SelectField<ExerciseStatus>(
          label: 'Statut',
          value: viewModel.status,
          emptyLabel: 'Tous',
          options: [
            for (final status in ExerciseStatus.values) (status, status.label),
          ],
          onChanged: viewModel.selectStatus,
        ),
      ],
    ),
  );
}
