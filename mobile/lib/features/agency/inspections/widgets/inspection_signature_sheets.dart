import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../viewmodels/inspection_signature_viewmodel.dart';

/// Feuille « Motif du refus de signer » : texte de 2 à 500 caractères.
/// Rend le motif saisi, ou null si la feuille est fermée sans enregistrer.
Future<String?> showRefusalSheet(BuildContext context) =>
    showPlancheSheet<String>(
      context,
      builder: (sheet) => _RefusalSheet(
        onSave: (reason) => Navigator.of(sheet).pop(reason),
        onCancel: () => Navigator.of(sheet).pop(),
      ),
    );

class const _RefusalSheet({
  required final ValueChanged<String> onSave,
  required final VoidCallback onCancel,
}) extends StatefulWidget {
  @override
  State<_RefusalSheet> createState() => _RefusalSheetState();
}

class _RefusalSheetState() extends State<_RefusalSheet> {
  final _reason = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    if (!InspectionSignatureViewModel.reasonValid(_reason.text)) {
      setState(() => _tried = true);
      return;
    }
    widget.onSave(_reason.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final bad =
        _tried && !InspectionSignatureViewModel.reasonValid(_reason.text);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSheetTitle('Motif du refus de signer'),
            PlancheSheetBody(
              children: [
                PlancheTextInput(
                  controller: _reason,
                  boxed: true,
                  maxLines: 5,
                  maxLength: 500,
                  hint: 'Ex. : le locataire conteste l’état de la cuisine',
                  semanticLabel: 'Motif du refus',
                  invalid: bad,
                  onChanged: (_) {
                    if (_tried) setState(() {});
                  },
                ),
                if (bad)
                  const Text(
                    InspectionSignatureViewModel.reasonRequired,
                    style: PlancheText.error,
                  ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      flex: 10,
                      child: PlancheOutlineButton(
                        label: 'Annuler',
                        onPressed: widget.onCancel,
                      ),
                    ),
                    Expanded(
                      flex: 14,
                      child: PlancheButton(
                        label: 'Enregistrer le refus',
                        icon: PlancheIcons.check,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
