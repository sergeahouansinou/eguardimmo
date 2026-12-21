import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';

Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String message,
  required String placeholder,
  required String submitLabel,
}) => showAppSheet<String>(
  context,
  builder: (_) => _ReasonSheet(
    title: title,
    message: message,
    placeholder: placeholder,
    submitLabel: submitLabel,
  ),
);

class const _ReasonSheet({
  required final String title,
  required final String message,
  required final String placeholder,
  required final String submitLabel,
}) extends StatefulWidget {
  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState() extends State<_ReasonSheet> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(widget.title, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(widget.message, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Motif',
            placeholder: widget.placeholder,
            controller: _controller,
            maxLines: 3,
            maxLength: 255,
            textInputAction: TextInputAction.done,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.length < 2) {
                return 'Indiquez un motif (2 caractères au moins).';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: widget.submitLabel,
            style: AppButtonStyle.danger,
            expanded: true,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Conserver',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
