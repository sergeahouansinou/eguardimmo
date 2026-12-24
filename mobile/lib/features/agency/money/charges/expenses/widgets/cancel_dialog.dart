import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/action_row.dart';
import 'expense_buttons.dart';
import 'expense_icons.dart';
import 'form/field_inputs.dart';
import 'form/fieldset.dart';

/// Motif d'annulation : le serveur exige 3 à 255 caractères.
Future<String?> askCancelReason(
  BuildContext context, {
  required String message,
  required String hint,
}) => showDialog<String>(
  context: context,
  builder: (_) => _CancelDialog(message: message, hint: hint),
);

class const _CancelDialog({
  required final String message,
  required final String hint,
}) extends StatefulWidget {
  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState() extends State<_CancelDialog> {
  static const _minLength = 3;
  static const _maxLength = 255;

  final _reason = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _valid => _reason.text.trim().length >= _minLength;

  void _confirm() {
    if (!_valid) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(_reason.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final invalid = _tried && !_valid;
    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md - 2,
          children: [
            Semantics(
              header: true,
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      ExpenseIcons.warning,
                      size: 23,
                      color: p.onDangerSoft,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Annuler la dépense',
                      style: theme.titleLarge?.copyWith(
                        color: p.onDangerSoft,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              widget.message,
              style: theme.bodyMedium?.copyWith(color: p.textSubtle),
            ),
            ExpenseFieldset(
              children: [
                FieldRow(
                  label: 'Motif de l’annulation',
                  required: true,
                  error: invalid
                      ? 'Le motif doit contenir au moins $_minLength caractères.'
                      : null,
                  child: FieldTextInput(
                    controller: _reason,
                    label: 'Motif de l’annulation',
                    hint: widget.hint,
                    invalid: invalid,
                    maxLength: _maxLength,
                    onChanged: (_) {
                      if (_tried) setState(() {});
                    },
                  ),
                ),
              ],
            ),
            ActionRow(
              children: [
                ExpenseTextAction(
                  label: 'Non',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ExpensePrimaryButton(
                  label: 'Oui, annuler',
                  danger: true,
                  onPressed: _confirm,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
