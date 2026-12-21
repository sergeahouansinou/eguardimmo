import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../../widgets/date_field.dart';
import '../../charges_route_names.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/exercise_input.dart';
import '../viewmodels/new_exercise_viewmodel.dart';
import '../widgets/regularization_text.dart';
import '../widgets/select_field.dart';

/// Création d'un exercice : bien et période. Les postes se saisissent
/// ensuite, sur la fiche de l'exercice. La période se saisit du premier au
/// dernier jour ; le serveur attend la fin exclue (lendemain du dernier jour).
class const ExerciseFormScreen({super.key}) extends StatefulWidget {
  @override
  State<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState() extends State<ExerciseFormScreen> {
  String? _propertyId;
  DateTime? _first;
  DateTime? _last;
  String? _error;
  WriteRefused? _refused;

  Future<void> _submit(NewExerciseViewModel viewModel) async {
    final first = _first;
    final last = _last;
    if (_propertyId == null || first == null || last == null) {
      setState(() => _error = 'Choisissez le bien et les deux dates.');
      return;
    }
    if (last.isBefore(first)) {
      setState(() => _error = 'Le dernier jour précède le premier jour.');
      return;
    }
    setState(() {
      _error = null;
      _refused = null;
    });
    final result = await viewModel.create(
      NewExerciseInput(
        propertyId: _propertyId!,
        periodStart: Formatters.isoDate(first),
        periodEnd: Formatters.isoDate(last.add(const Duration(days: 1))),
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        await Navigator.pushReplacementNamed<Object?, Object?>(
          context,
          ChargesRoutes.exercise,
          arguments: ResourceArgs(viewModel.createdId!, tab: 1),
        );
      case WriteRefused():
        setState(() {
          _refused = result;
          _error = RegularizationText.refusal(result);
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewExerciseViewModel>();
    final choices = context.chargesChoices;
    return SubPageScaffold(
      title: 'Nouvel exercice',
      fallbackRoute: MoneyRoutes.exercises,
      footer: AppButton(
        label: 'Créer l’exercice',
        expanded: true,
        loading: viewModel.busy,
        onPressed: viewModel.busy || choices == null
            ? null
            : () => _submit(viewModel),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          if (choices == null)
            const InlineMessage(
              message: 'Chargement des biens en cours…',
              tone: PillTone.info,
            )
          else ...[
            SelectField<String>(
              label: 'Bien',
              value: _propertyId,
              placeholder: 'Choisir un bien',
              options: [for (final p in choices.properties) (p.id, p.name)],
              errorText: RegularizationText.field(_refused, 'property_id'),
              onChanged: (value) => setState(() => _propertyId = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            DateField(
              label: 'Premier jour de la période',
              value: _first,
              errorText: RegularizationText.field(_refused, 'period_start'),
              onChanged: (value) => setState(() => _first = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            DateField(
              label: 'Dernier jour de la période',
              value: _last,
              errorText: RegularizationText.field(_refused, 'period_end'),
              onChanged: (value) => setState(() => _last = value),
            ),
          ],
        ],
      ),
    );
  }
}
