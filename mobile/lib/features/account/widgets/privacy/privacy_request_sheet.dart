import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/privacy_request.dart';

typedef PrivacySubmission = ({bool sent, String? error});

/// Feuille de demande de la maquette 47. Avec [limit], le choix entre
/// restriction et opposition s'affiche ; sinon la demande est un export
/// (portabilité). Le mot de passe n'est gardé que le temps de la saisie.
Future<bool> showPrivacyRequestSheet(
  BuildContext context, {
  required bool limit,
  required Future<PrivacySubmission> Function(PrivacyKind kind, String password)
  onSubmit,
}) async {
  final sent = await showPlancheSheet<bool>(
    context,
    title: limit ? 'Limiter ou refuser un traitement' : 'Exporter mes données',
    builder: (_) => _Panel(limit: limit, onSubmit: onSubmit),
  );
  return sent ?? false;
}

class const _Panel({
  required final bool limit,
  required final Future<PrivacySubmission> Function(
    PrivacyKind kind,
    String password,
  )
  onSubmit,
}) extends StatefulWidget {
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState() extends State<_Panel> {
  final _password = TextEditingController();
  PrivacyKind _kind = PrivacyKind.restriction;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Saisissez votre mot de passe pour continuer.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final kind = widget.limit ? _kind : PrivacyKind.portability;
    final result = await widget.onSubmit(kind, _password.text);
    if (!mounted) return;
    if (result.sent) {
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
        if (widget.limit)
          PlancheSegments<PrivacyKind>(
            label: 'Type de demande',
            options: const [
              (PrivacyKind.restriction, 'Restriction'),
              (PrivacyKind.objection, 'Opposition'),
            ],
            selected: _kind,
            onSelected: (kind) => setState(() => _kind = kind),
          ),
        const Text(
          'Pour votre sécurité, confirmez votre mot de passe avant d’envoyer la demande.',
          style: PlancheText.t2,
        ),
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Mot de passe',
              placeholder: 'Votre mot de passe',
              controller: _password,
              isRequired: true,
              obscure: true,
              error: _error,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _submit(),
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
              flex: 2,
              child: PlancheButton(
                label: 'Envoyer la demande',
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
