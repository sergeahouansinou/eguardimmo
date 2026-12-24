import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/reauth/reauth_service.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../services/account_service.dart';

/// Preuve d'identité demandée par le serveur (403 `reauthentication_required`).
/// Avec la double authentification le mot de passe ne suffit jamais : code à
/// 6 chiffres ou code de secours ; sinon le mot de passe. Renvoie vrai quand
/// le serveur a accepté la preuve, faux si la personne renonce. Rien de ce
/// qui est saisi n'est gardé après la fermeture de la feuille.
Future<bool> showProofSheet(
  BuildContext context, {
  required AccountService service,
  required bool twoFactor,
}) async {
  final proven = await showPlancheSheet<bool>(
    context,
    title: 'Confirmez votre identité',
    builder: (_) => _ProofPanel(service: service, twoFactor: twoFactor),
  );
  return proven ?? false;
}

class const _ProofPanel({
  required final AccountService service,
  required final bool twoFactor,
}) extends StatefulWidget {
  @override
  State<_ProofPanel> createState() => _ProofPanelState();
}

class _ProofPanelState() extends State<_ProofPanel> {
  final _value = TextEditingController();
  ReauthMethod _method = ReauthMethod.code;
  String? _error;
  bool _busy = false;

  ReauthMethod get _active =>
      widget.twoFactor ? _method : ReauthMethod.password;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _pick(ReauthMethod method) => setState(() {
    _method = method;
    _error = null;
    _value.clear();
  });

  String get _missing => switch (_active) {
    ReauthMethod.code =>
      'Saisissez les 6 chiffres affichés dans votre application.',
    ReauthMethod.recoveryCode => 'Saisissez un code de secours.',
    ReauthMethod.password => 'Saisissez votre mot de passe pour continuer.',
  };

  Future<void> _confirm() async {
    if (_busy) return;
    final text = _value.text.trim();
    final valid = switch (_active) {
      ReauthMethod.code => RegExp(r'^\d{6}$').hasMatch(text),
      ReauthMethod.recoveryCode => text.isNotEmpty,
      ReauthMethod.password => _value.text.isNotEmpty,
    };
    if (!valid) {
      setState(() => _error = _missing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.prove(
        _active,
        _active == ReauthMethod.password ? _value.text : text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.code == 'reauthentication_invalid'
            ? switch (_active) {
                ReauthMethod.password => 'Mot de passe incorrect.',
                _ => 'Code incorrect ou déjà utilisé.',
              }
            : ApiErrorText.of(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final method = _active;
    return PlancheSheetPanel(
      children: [
        Text(
          widget.twoFactor
              ? 'Cette action sensible demande un code de votre application d’authentification.'
              : 'Cette action sensible demande votre mot de passe.',
          style: PlancheText.t2,
        ),
        if (widget.twoFactor)
          PlancheSegments<ReauthMethod>(
            label: 'Type de preuve',
            options: const [
              (ReauthMethod.code, 'Code à 6 chiffres'),
              (ReauthMethod.recoveryCode, 'Code de secours'),
            ],
            selected: method,
            onSelected: _pick,
          ),
        PlancheFieldGroup(
          children: [
            PlancheField(
              key: ValueKey(method),
              label: switch (method) {
                ReauthMethod.code => 'Code à 6 chiffres',
                ReauthMethod.recoveryCode => 'Code de secours',
                ReauthMethod.password => 'Mot de passe',
              },
              placeholder: switch (method) {
                ReauthMethod.code => '000000',
                ReauthMethod.recoveryCode => 'abcd-efgh-ijkl',
                ReauthMethod.password => 'Votre mot de passe',
              },
              controller: _value,
              isRequired: true,
              obscure: method == ReauthMethod.password,
              autocorrect: false,
              error: _error,
              autofocus: true,
              keyboardType: method == ReauthMethod.code
                  ? TextInputType.number
                  : TextInputType.text,
              maxLength: method == ReauthMethod.code ? 6 : null,
              inputFormatters: method == ReauthMethod.code
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
              autofillHints: switch (method) {
                ReauthMethod.code => const [AutofillHints.oneTimeCode],
                ReauthMethod.recoveryCode => null,
                ReauthMethod.password => const [AutofillHints.password],
              },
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
