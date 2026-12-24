import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/planche/planche.dart';

/// Code d'appariement à 6 chiffres reçu avec l'invitation propriétaire. Le
/// serveur ne l'accepte jamais sans lui : la feuille reste ouverte tant que
/// [submit] renvoie un message d'erreur, et se ferme sur `true` quand
/// l'invitation est acceptée. Rien de saisi n'est gardé.
Future<bool> showOwnerCodeSheet(
  BuildContext context, {
  required String organizationName,
  required Future<String?> Function(String code) submit,
}) async {
  final accepted = await showPlancheSheet<bool>(
    context,
    title: 'Code d’appariement',
    builder: (_) =>
        _CodePanel(organizationName: organizationName, submit: submit),
  );
  return accepted ?? false;
}

class const _CodePanel({
  required final String organizationName,
  required final Future<String?> Function(String code) submit,
}) extends StatefulWidget {
  @override
  State<_CodePanel> createState() => _CodePanelState();
}

class _CodePanelState() extends State<_CodePanel> {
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
    final text = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(text)) {
      setState(() => _error = 'Saisissez les 6 chiffres du code reçu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.submit(text);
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
          'Saisissez le code à 6 chiffres reçu avec l’invitation de '
          '${widget.organizationName}. En acceptant, vous liez votre compte '
          'à cet espace propriétaire.',
          style: PlancheText.t2,
        ),
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Code à 6 chiffres',
              placeholder: '000000',
              controller: _code,
              isRequired: true,
              autocorrect: false,
              autofocus: true,
              error: _error,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofillHints: const [AutofillHints.oneTimeCode],
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _confirm(),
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
                label: 'Accepter',
                icon: PlancheIcons.checkmark,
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
