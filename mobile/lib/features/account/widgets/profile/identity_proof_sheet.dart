import 'package:flutter/material.dart';

import '../../../../core/reauth/reauth_service.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/planche/planche.dart';

/// Preuve d'identité par mot de passe (maquette 32) : renvoie vrai quand le
/// serveur a accepté la preuve, faux si la personne renonce.
Future<bool> showIdentityProofSheet(
  BuildContext context, {
  required ReauthService service,
}) async {
  final proven = await showPlancheSheet<bool>(
    context,
    title: 'Confirmez votre identité',
    builder: (_) => _IdentityProof(service: service),
  );
  return proven ?? false;
}

class const _IdentityProof({required final ReauthService service})
    extends StatefulWidget {
  @override
  State<_IdentityProof> createState() => _IdentityProofState();
}

class _IdentityProofState() extends State<_IdentityProof> {
  static const missing = 'Mot de passe requis.';
  static const wrong = 'Mot de passe incorrect.';

  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = missing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.prove(ReauthMethod.password, _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.code == 'reauthentication_invalid'
            ? wrong
            : ApiErrorText.of(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        const Text(
          'Pour modifier votre téléphone ou votre e-mail, saisissez votre mot de passe.',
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
