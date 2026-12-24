import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../security/form_intro.dart';

/// Étape 1 : présentation et confirmation du mot de passe.
class const IntroStep({
  super.key,
  required final bool pending,
  required final bool busy,
  required final Future<String?> Function(String password) onStart,
}) extends StatefulWidget {
  @override
  State<IntroStep> createState() => _IntroStepState();
}

class _IntroStepState() extends State<IntroStep> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (widget.busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Saisissez votre mot de passe pour continuer.');
      return;
    }
    setState(() => _error = null);
    final error = await widget.onStart(_password.text);
    if (!mounted) return;
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        if (widget.pending)
          const PlancheNote(
            text: 'Une activation précédente n’a pas été terminée. Recommencez pour obtenir un nouveau QR code.',
            icon: PlancheIcons.infoCircle,
          ),
        const FormIntro(
          icon: PlancheIcons.qrcode,
          title: 'Protégez votre compte',
          text: 'À chaque connexion, un code à 6 chiffres généré par une application d’authentification (Google Authenticator, Authy, 1Password…) sera demandé en plus de votre mot de passe.',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Confirmez votre mot de passe',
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
                  onSubmitted: (_) => _start(),
                ),
              ],
            ),
            PlancheButton(
              label: 'Commencer',
              loading: widget.busy,
              expanded: true,
              onPressed: _start,
            ),
          ],
        ),
      ],
    );
  }
}
