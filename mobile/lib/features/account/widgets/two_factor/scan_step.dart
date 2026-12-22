import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/security_overview.dart';
import '../../utils/sensitive_clipboard.dart';
import 'code_field.dart';
import 'qr_code_view.dart';
import 'secret_key_box.dart';

/// Étape 2 : QR code, clé de configuration et vérification du premier code.
class const ScanStep({
  super.key,
  required final TwoFactorSetup setup,
  required final bool busy,
  required final VoidCallback onBack,
  required final Future<String?> Function(String code) onVerify,
}) extends StatefulWidget {
  @override
  State<ScanStep> createState() => _ScanStepState();
}

class _ScanStepState() extends State<ScanStep> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (widget.busy) return;
    if (!sixDigits.hasMatch(_code.text)) {
      setState(
        () => _error =
            'Saisissez les 6 chiffres affichés dans votre application.',
      );
      return;
    }
    setState(() => _error = null);
    final error = await widget.onVerify(_code.text);
    if (!mounted) return;
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final setup = widget.setup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            spacing: 10,
            children: [
              Semantics(
                header: true,
                child: const Text('Scannez le QR code', style: PlancheText.h),
              ),
              const Text(
                'Ouvrez votre application d’authentification et scannez ce code, ou saisissez la clé ci-dessous.',
                textAlign: TextAlign.center,
                style: PlancheText.t2,
              ),
              QrCodeView(data: setup.otpauthUri),
              SecretKeyBox(secret: setup.groupedSecret),
              PlancheTextButton(
                label: 'Copier la clé',
                icon: PlancheIcons.docOnDoc,
                iconFirst: true,
                small: true,
                onPressed: () async {
                  await SensitiveClipboard.copy(setup.secret);
                  if (context.mounted) showPlancheToast(context, 'Clé copiée');
                },
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            CodeField(
              controller: _code,
              error: _error,
              large: true,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _verify(),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheGhostButton(
                    label: 'Retour',
                    underline: false,
                    onPressed: widget.busy ? null : widget.onBack,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: PlancheButton(
                    label: 'Vérifier le code',
                    loading: widget.busy,
                    expanded: true,
                    onPressed: _verify,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
