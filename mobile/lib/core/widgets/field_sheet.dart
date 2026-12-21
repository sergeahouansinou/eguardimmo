import 'package:flutter/material.dart';

import '../reauth/guarded_write.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'app_text_field.dart';
import 'inline_message.dart';

class const SheetField({
  required final String key,
  required final String label,
  required final String placeholder,
  final String initial = '',
  final String? Function(String?)? validator,
  final TextInputType? keyboardType,
  final bool obscure = false,
  final int maxLines = 1,
  final int? maxLength,
  final Iterable<String>? autofillHints,
  final String? serverKey,
}) {}

typedef FieldSheetSubmit = Future<GuardedOutcome> Function(
  BuildContext context,
  Map<String, String> values,
);

/// Feuille de saisie : valide en local, envoie, affiche le refus du serveur
/// (message général et erreurs par champ) sans refermer. Renvoie true une
/// fois l'écriture confirmée.
Future<bool> showFieldSheet(
  BuildContext context, {
  required String title,
  required List<SheetField> fields,
  required FieldSheetSubmit submit,
  String submitLabel = 'Enregistrer',
  String? intro,
}) async {
  final done = await showAppSheet<bool>(
    context,
    builder: (_) => _FieldSheet(
      title: title,
      intro: intro,
      fields: fields,
      submit: submit,
      submitLabel: submitLabel,
    ),
  );
  return done ?? false;
}

class const _FieldSheet({
  required final String title,
  required final String? intro,
  required final List<SheetField> fields,
  required final FieldSheetSubmit submit,
  required final String submitLabel,
}) extends StatefulWidget {
  @override
  State<_FieldSheet> createState() => _FieldSheetState();
}

class _FieldSheetState() extends State<_FieldSheet> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initial),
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
          final shown = widget.fields.any(
            (field) => fieldErrors.containsKey(field.serverKey ?? field.key),
          );
          _error = shown ? null : message;
        });
        _form.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (widget.intro case final intro?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              intro,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.palette.textMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final field in widget.fields) ...[
            AppTextField(
              label: field.label,
              placeholder: field.placeholder,
              controller: _controllers[field.key]!,
              keyboardType: field.keyboardType,
              obscureText: field.obscure,
              maxLines: field.maxLines,
              maxLength: field.maxLength,
              autofillHints: field.autofillHints,
              validator: (value) =>
                  field.validator?.call(value) ??
                  _fieldErrors[field.serverKey ?? field.key]?.first,
            ),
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
