import 'package:flutter/material.dart';

import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_style.dart';

/// Motif obligatoire (3 caractères au moins) avant d'annuler un pointage ;
/// renvoie null si l'utilisateur renonce.
Future<String?> askUndoReason(BuildContext context) =>
    showAgSheet<String>(context, builder: (_) => const _ReasonForm());

class const _ReasonForm() extends StatefulWidget {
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

  void _submit() {
    final text = _reason.text.trim();
    if (text.length < 3) {
      setState(() => _error = 'Le motif doit faire 3 caractères au moins.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetTitle(title: 'Annuler le pointage ?'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Text(
                  'Le mouvement redevient à pointer.',
                  style: AgText.caption,
                ),
                AgFieldSet(
                  children: [
                    AgFieldRow(
                      label: 'Motif',
                      required: true,
                      error: _error,
                      stacked: true,
                      child: AgTextInput(
                        controller: _reason,
                        placeholder: 'Ex. Pointage sur le mauvais loyer',
                        semanticLabel: 'Motif de l’annulation',
                        maxLength: 255,
                        invalid: _error != null,
                        onChanged: (_) => setState(() => _error = null),
                      ),
                    ),
                  ],
                ),
                AgButton(
                  label: 'Annuler le pointage',
                  danger: true,
                  expanded: true,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
