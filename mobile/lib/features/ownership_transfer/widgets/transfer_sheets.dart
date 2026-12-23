import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../viewmodels/ownership_transfer_viewmodel.dart';

typedef TransferSubmit = Future<TransferAction> Function(String value);

/// Confirmation du mot de passe pour reprendre l'agence : vrai quand le
/// serveur a accepté le transfert, faux si la personne renonce.
Future<bool> showTransferAcceptSheet(
  BuildContext context, {
  required TransferSubmit onSubmit,
}) async {
  final done = await showPlancheSheet<bool>(
    context,
    title: 'Confirmer la reprise de propriété',
    builder: (_) => _SheetPanel(
      message: 'Saisissez votre mot de passe pour confirmer : vous deviendrez propriétaire de cette agence.',
      onSubmit: onSubmit,
      password: true,
    ),
  );
  return done ?? false;
}

/// Refus du transfert avec une raison facultative.
Future<bool> showTransferRefuseSheet(
  BuildContext context, {
  required TransferSubmit onSubmit,
}) async {
  final done = await showPlancheSheet<bool>(
    context,
    title: 'Refuser le transfert',
    builder: (_) => _SheetPanel(
      message: 'Vous pouvez indiquer une raison (facultatif). Le propriétaire actuel sera notifié.',
      onSubmit: onSubmit,
      password: false,
    ),
  );
  return done ?? false;
}

class const _SheetPanel({
  required final String message,
  required final TransferSubmit onSubmit,
  required final bool password,
}) extends StatefulWidget {
  @override
  State<_SheetPanel> createState() => _SheetPanelState();
}

class _SheetPanelState() extends State<_SheetPanel> {
  final _input = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (widget.password && _input.text.isEmpty) {
      setState(() => _error = OwnershipTransferViewModel.missingPassword);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSubmit(_input.text);
    if (!mounted) return;
    if (result.done) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = result.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        Text(widget.message, style: PlancheText.t2),
        PlancheFieldGroup(
          children: [
            if (widget.password)
              PlancheField(
                label: 'Mot de passe',
                placeholder: 'Votre mot de passe',
                controller: _input,
                isRequired: true,
                obscure: true,
                error: _error,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _submit(),
              )
            else
              PlancheField(
                label: 'Raison (optionnel)',
                placeholder: 'Ex. Je ne souhaite pas reprendre l’agence',
                controller: _input,
                multiline: true,
                maxLength: 500,
                error: _error,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PlancheGhostButton(
                label: 'Annuler',
                underline: false,
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
              ),
            ),
            Expanded(
              child: PlancheButton(
                label: widget.password ? 'Confirmer' : 'Refuser',
                tone: widget.password
                    ? PlancheButtonTone.primary
                    : PlancheButtonTone.destructive,
                loading: _busy,
                expanded: true,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
