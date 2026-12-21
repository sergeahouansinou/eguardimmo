import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/field_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';

sealed class const FormEntry();

final class const TextEntry(final SheetField field) extends FormEntry;

final class const ChoiceEntry({
  required final String key,
  required final String label,
  required final List<(String value, String label)> options,
  required final String initial,
}) extends FormEntry;

typedef TeamFormSubmit = Future<GuardedOutcome> Function(
  BuildContext context,
  Map<String, String> values,
);

Future<bool> showTeamFormSheet(
  BuildContext context, {
  required String title,
  required List<FormEntry> entries,
  required TeamFormSubmit submit,
  String submitLabel = 'Enregistrer',
  String? intro,
}) async {
  final done = await showAppSheet<bool>(
    context,
    builder: (_) => _TeamFormSheet(
      title: title,
      intro: intro,
      entries: entries,
      submit: submit,
      submitLabel: submitLabel,
    ),
  );
  return done ?? false;
}

class const _TeamFormSheet({
  required final String title,
  required final String? intro,
  required final List<FormEntry> entries,
  required final TeamFormSubmit submit,
  required final String submitLabel,
}) extends StatefulWidget {
  @override
  State<_TeamFormSheet> createState() => _TeamFormSheetState();
}

class _TeamFormSheetState() extends State<_TeamFormSheet> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final entry in widget.entries)
      if (entry case TextEntry(:final field))
        field.key: TextEditingController(text: field.initial),
  };
  late final Map<String, String> _choices = {
    for (final entry in widget.entries)
      if (entry case ChoiceEntry(:final key, :final initial)) key: initial,
  };
  Map<String, List<String>> _fieldErrors = {};
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _fieldErrors = {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final outcome = await widget.submit(context, {
      for (final entry in _controllers.entries) entry.key: entry.value.text,
      ..._choices,
    });
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        Navigator.of(context).pop(true);
      case GuardedCancelled():
        setState(() => _busy = false);
      case GuardedRefused(:final message, :final fieldErrors):
        setState(() {
          _busy = false;
          _fieldErrors = fieldErrors;
          _error = _controllers.keys.any(fieldErrors.containsKey)
              ? null
              : message;
        });
        _form.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(widget.title, style: theme.textTheme.titleLarge),
          ),
          if (widget.intro case final intro?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(intro, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final entry in widget.entries) ...[
            switch (entry) {
              TextEntry(:final field) => AppTextField(
                label: field.label,
                placeholder: field.placeholder,
                controller: _controllers[field.key]!,
                keyboardType: field.keyboardType,
                maxLines: field.maxLines,
                maxLength: field.maxLength,
                autofillHints: field.autofillHints,
                validator: (value) =>
                    field.validator?.call(value) ??
                    _fieldErrors[field.serverKey ?? field.key]?.first,
              ),
              ChoiceEntry() => _ChoiceGroup(
                entry: entry,
                selected: _choices[entry.key]!,
                onSelected: (value) =>
                    setState(() => _choices[entry.key] = value),
              ),
            },
            const SizedBox(height: AppSpacing.md),
          ],
          if (_error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: widget.submitLabel,
            expanded: true,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class const _ChoiceGroup({
  required final ChoiceEntry entry,
  required final String selected,
  required final ValueChanged<String> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(entry.label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: AppSpacing.sm),
      ChoiceWrap(
        children: [
          for (final (value, label) in entry.options)
            AppChoiceChip(
              label: label,
              selected: value == selected,
              onSelected: () => onSelected(value),
            ),
        ],
      ),
    ],
  );
}
