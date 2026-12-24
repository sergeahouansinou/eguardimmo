import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../money/widgets/date_field.dart';
import '../../viewmodels/regularization_form_viewmodel.dart';
import '../shared/reg_error.dart';
import '../shared/reg_section_title.dart';
import '../shared/regularization_icons.dart';

/// Étape 3 : période, et confirmation de prescription quand elle s'applique.
class const PeriodStep({
  super.key,
  required final RegularizationFormViewModel viewModel,
  required final bool showErrors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final error = showErrors ? viewModel.periodError : null;
    final ackError = showErrors ? viewModel.acknowledgementMissing : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const RegSectionTitle('3. Période de régularisation'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: DateField(
                label: 'Début *',
                value: viewModel.from,
                firstDate: DateTime(2000),
                lastDate: DateTime(DateTime.now().year + 2),
                onChanged: viewModel.setFrom,
              ),
            ),
            Expanded(
              child: DateField(
                label: 'Fin *',
                value: viewModel.to,
                firstDate: DateTime(2000),
                lastDate: DateTime(DateTime.now().year + 2),
                onChanged: viewModel.setTo,
              ),
            ),
          ],
        ),
        if (error != null) RegError(error),
        if (viewModel.prescriptionConcerned)
          Material(
            color: p.warningSoft,
            borderRadius: AppRadius.card,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.sm - 2,
                    children: [
                      Icon(RegIcons.warning, size: 14, color: p.onWarningSoft),
                      Expanded(
                        child: Text(
                          'La fin de cet exercice date de plus de 3 ans : les charges sont prescrites sauf interruption.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.onWarningSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    value: viewModel.acknowledged,
                    onChanged: (_) => viewModel.toggleAcknowledged(),
                    title: Text(
                      'Je confirme en connaissance de la prescription.',
                      style: theme.textTheme.bodySmall?.copyWith(color: p.text),
                    ),
                  ),
                  if (ackError != null) RegError(ackError),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
