import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/form_sheet.dart';
import '../../common/models/charges_enums.dart';
import '../models/exercise_input.dart';

String? _reasonError(String? value) {
  final length = value?.trim().length ?? 0;
  if (length < 3) return 'Indiquez un motif (3 caractères au moins).';
  return null;
}

Future<PlanInput?> askInstallmentPlan(BuildContext context) =>
    showAppSheet<PlanInput>(context, builder: (_) => const _PlanSheet());

Future<String?> askRectificationReason(BuildContext context) =>
    showAppSheet<String>(context, builder: (_) => const _RectifySheet());

class const _PlanSheet() extends StatefulWidget {
  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState() extends State<_PlanSheet> {
  final _reason = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  PlanBasis _basis = PlanBasis.lateStatement;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(PlanInput(_basis, _reason.text));
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: FormSheet(
      title: 'Échelonner sur douze mois',
      submitLabel: 'Enregistrer l’échéancier',
      onSubmit: _submit,
      children: [
        Text(
          'Le solde est réparti sur douze mensualités. L’échéancier est tracé avec son fondement et son motif.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final basis in PlanBasis.values)
              AppChoiceChip(
                label: basis.label,
                selected: _basis == basis,
                onSelected: () => setState(() => _basis = basis),
              ),
          ],
        ),
        AppTextField(
          label: 'Motif',
          placeholder: 'Ex. Demande écrite du locataire du 3 mars',
          controller: _reason,
          maxLines: 3,
          maxLength: 255,
          validator: _reasonError,
        ),
      ],
    ),
  );
}

class const _RectifySheet() extends StatefulWidget {
  @override
  State<_RectifySheet> createState() => _RectifySheetState();
}

class _RectifySheetState() extends State<_RectifySheet> {
  final _reason = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_reason.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormSheet(
          title: 'Rectifier ce décompte',
          submitLabel: 'Ouvrir la rectification',
          onSubmit: _submit,
          children: [
            Text(
              'Un nouvel exercice est ouvert pour recalculer ce décompte. Le décompte émis reste consultable jusqu’à son remplacement.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            AppTextField(
              label: 'Motif',
              placeholder: 'Ex. Facture d’eau omise',
              controller: _reason,
              maxLines: 3,
              maxLength: 255,
              validator: _reasonError,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Revenir',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
