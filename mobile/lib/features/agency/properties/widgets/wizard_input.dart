import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/ag_form.dart';

/// Ligne « libellé + saisie » de l'assistant : le contrôleur est créé avec la
/// valeur déjà saisie, de sorte qu'un retour sur l'étape la retrouve.
class const WizardInput({
  super.key,
  required final String label,
  required final String initial,
  required final ValueChanged<String> onChanged,
  final String? hint,
  final String? error,
  final bool required = false,
  final TextInputType? keyboardType,
  final List<TextInputFormatter>? inputFormatters,
  final int maxLines = 1,
}) extends StatefulWidget {
  @override
  State<WizardInput> createState() => _WizardInputState();
}

class _WizardInputState() extends State<WizardInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AgFieldRow(
    label: widget.label,
    required: widget.required,
    error: widget.error,
    child: AgInlineInput(
      controller: _controller,
      hint: widget.hint,
      semanticLabel: widget.label,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      invalid: widget.error != null,
      maxLines: widget.maxLines,
      onChanged: widget.onChanged,
    ),
  );
}
