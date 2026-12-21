import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_sheet.dart';

/// Demandée quand le serveur refuse l'émission d'un exercice ancien : la
/// case doit être cochée avant de renvoyer avec `acknowledge_prescription`.
Future<bool> askPrescriptionAcknowledgement(
  BuildContext context, {
  required String message,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) => _PrescriptionSheet(message),
    ) ??
    false;

class const _PrescriptionSheet(final String message) extends StatefulWidget {
  @override
  State<_PrescriptionSheet> createState() => _PrescriptionSheetState();
}

class _PrescriptionSheetState() extends State<_PrescriptionSheet> {
  bool _acknowledged = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Risque de prescription',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(widget.message, style: theme.textTheme.bodyLarge),
        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _acknowledged,
          title: const Text('Je reconnais le risque de prescription'),
          onChanged: (value) => setState(() => _acknowledged = value ?? false),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Émettre malgré tout',
          expanded: true,
          onPressed: _acknowledged
              ? () => Navigator.of(context).pop(true)
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Revenir',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
