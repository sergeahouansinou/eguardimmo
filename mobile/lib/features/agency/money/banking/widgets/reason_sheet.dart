import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/inline_message.dart';

/// Demande un motif (3 caractères au moins) avant une action sensible ;
/// renvoie null si l'utilisateur renonce.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String hint,
  required String confirmLabel,
}) => showAppSheet<String>(
  context,
  builder: (sheetContext) =>
      _ReasonForm(title: title, hint: hint, confirmLabel: confirmLabel),
);

class const _ReasonForm({
  required final String title,
  required final String hint,
  required final String confirmLabel,
}) extends StatefulWidget {
  @override
  State<_ReasonForm> createState() => _ReasonFormState();
}

class _ReasonFormState() extends State<_ReasonForm> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
      Text(widget.hint, style: Theme.of(context).textTheme.bodyMedium),
      AppTextField(
        label: 'Motif',
        placeholder: 'Ex. Fichier importé sur le mauvais compte',
        controller: _reason,
        maxLength: 255,
      ),
      if (_error case final message?) InlineMessage(message: message),
      AppButton(
        label: widget.confirmLabel,
        expanded: true,
        onPressed: () {
          final text = _reason.text.trim();
          if (text.length < 3) {
            setState(
              () => _error = 'Le motif doit faire 3 caractères au moins.',
            );
            return;
          }
          Navigator.pop(context, text);
        },
      ),
    ],
  );
}
