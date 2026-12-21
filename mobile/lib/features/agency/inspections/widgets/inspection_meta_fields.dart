import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/inspection.dart';
import 'inspection_meta_controller.dart';

/// Champs communs : type, date, auteur, signataires déclarés et, pour une
/// sortie, la conformité à l'entrée. Dans un `Form` du parent.
class const InspectionMetaFields({
  super.key,
  required final InspectionMetaController controller,
  final bool showKind = true,
}) extends StatelessWidget {
  static final firstDay = DateTime(2000);

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Indiquez le nom (2 caractères au moins).';
    return text.length > 120 ? '120 caractères au plus.' : null;
  }

  static String? capacity(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Indiquez la qualité (2 caractères au moins).';
    return text.length > 60 ? '60 caractères au plus.' : null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final theme = Theme.of(context);
      final today = context.read<AppClock>().now();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showKind) ...[
            Text('Type', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                for (final kind in InspectionKind.values)
                  AppChoiceChip(
                    label: kind.label,
                    selected: kind == controller.kind,
                    onSelected: () => controller.setKind(kind),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text('Date de réalisation', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: Formatters.dateLong(controller.date),
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: controller.date.isAfter(today)
                    ? today
                    : controller.date,
                firstDate: firstDay,
                lastDate: DateTime(today.year, today.month, today.day),
              );
              if (picked != null) controller.setDate(picked);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Réalisé par', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ChoiceWrap(
            children: [
              for (final performer in InspectionPerformer.values)
                AppChoiceChip(
                  label: performer.label,
                  selected: performer == controller.performer,
                  onSelected: () => controller.setPerformer(performer),
                ),
            ],
          ),
          if (controller.kind == InspectionKind.exit) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Sortie conforme à l’entrée ?',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            ChoiceWrap(
              children: [
                AppChoiceChip(
                  label: 'Conforme',
                  selected: controller.exitMatches == true,
                  onSelected: () => controller.setExitMatches(true),
                ),
                AppChoiceChip(
                  label: 'Dégradations constatées',
                  selected: controller.exitMatches == false,
                  onSelected: () => controller.setExitMatches(false),
                ),
                AppChoiceChip(
                  label: 'À renseigner plus tard',
                  selected: controller.exitMatches == null,
                  onSelected: () => controller.setExitMatches(null),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Elle fixe le délai de restitution du dépôt de garantie ; elle est exigée avant la publication.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('Signataires déclarés', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          for (final draft in controller.signatories) ...[
            _SignatoryFields(
              draft: draft,
              onRemove: () => controller.removeSignatory(draft),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (controller.canAddSignatory)
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Ajouter un signataire',
                style: AppButtonStyle.outline,
                onPressed: controller.addSignatory,
              ),
            ),
        ],
      );
    },
  );
}

class const _SignatoryFields({
  required final SignatoryDraft draft,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        label: 'Nom',
        placeholder: 'Ex. : Marie Dupont',
        controller: draft.name,
        validator: InspectionMetaFields.name,
        maxLength: 120,
      ),
      const SizedBox(height: AppSpacing.sm),
      AppTextField(
        label: 'Qualité',
        placeholder: 'Ex. : Locataire',
        controller: draft.capacity,
        validator: InspectionMetaFields.capacity,
        maxLength: 60,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onRemove,
          child: const Text('Retirer ce signataire'),
        ),
      ),
    ],
  );
}
