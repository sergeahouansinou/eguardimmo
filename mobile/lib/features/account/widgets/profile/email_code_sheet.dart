import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Saisie du code à 6 chiffres envoyé à la nouvelle adresse. [submit] renvoie
/// un message d'échec, ou null quand le serveur a confirmé le changement.
Future<bool> showEmailCodeSheet(
  BuildContext context, {
  required String email,
  required Future<String?> Function(String code) submit,
}) async {
  final confirmed = await showPlancheSheet<bool>(
    context,
    title: 'Code de confirmation',
    builder: (_) => _EmailCode(email: email, submit: submit),
  );
  return confirmed ?? false;
}

class const _EmailCode({
  required final String email,
  required final Future<String?> Function(String code) submit,
}) extends StatefulWidget {
  @override
  State<_EmailCode> createState() => _EmailCodeState();
}

class _EmailCodeState() extends State<_EmailCode> {
  static final _digits = RegExp(r'^\d{6}$');

  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final value = _code.text.trim();
    if (!_digits.hasMatch(value)) {
      setState(() => _error = 'Saisissez les 6 chiffres du code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.submit(value);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        Text(
          'Saisissez le code reçu à ${widget.email}. Il reste valable 15 minutes.',
          style: PlancheText.t2,
        ),
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Code',
              placeholder: '123456',
              controller: _code,
              isRequired: true,
              error: _error,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofillHints: const [AutofillHints.oneTimeCode],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _confirm(),
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PlancheGhostButton(
                label: 'Plus tard',
                underline: false,
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
              ),
            ),
            Expanded(
              child: PlancheButton(
                label: 'Confirmer',
                loading: _busy,
                expanded: true,
                onPressed: _confirm,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
