import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/form_sheet.dart';
import '../../common/models/charges_enums.dart';
import '../models/exercise_input.dart';
import 'shared/reg_segments.dart';

const reasonLengthMessage = 'Le motif doit contenir entre 3 et 255 caractères.';

String? _reasonError(String? value) {
  final length = value?.trim().length ?? 0;
  return length < 3 || length > 255 ? reasonLengthMessage : null;
}

const _basisLabels = {
  PlanBasis.lateStatement: 'Décompte tardif',
  PlanBasis.agreement: 'Accord avec le locataire',
};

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
      title: 'Plan en 12 mensualités',
      submitLabel: 'Enregistrer le plan',
      onSubmit: _submit,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text('Fondement *', style: Theme.of(context).textTheme.labelLarge),
            RegSegments<PlanBasis>(
              semanticLabel: 'Fondement',
              options: [
                for (final entry in _basisLabels.entries)
                  (entry.key, entry.value),
              ],
              selected: _basis,
              onChanged: (value) => setState(() => _basis = value),
            ),
          ],
        ),
        AppTextField(
          label: 'Motif *',
          placeholder: 'Ex. accord écrit du locataire',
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
    child: FormSheet(
      title: 'Rectifier le décompte',
      submitLabel: 'Rectifier le décompte',
      onSubmit: _submit,
      children: [
        Text(
          'Le décompte émis est remplacé par un nouveau calcul ; l’ancien reste consultable.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        AppTextField(
          label: 'Motif de la rectification *',
          placeholder: 'Ex. facture de chauffage corrigée par le syndic',
          controller: _reason,
          maxLines: 3,
          maxLength: 255,
          validator: _reasonError,
        ),
      ],
    ),
  );
}
