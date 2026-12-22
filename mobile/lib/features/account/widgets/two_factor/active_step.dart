import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/security_overview.dart';
import '../../utils/account_dates.dart';
import 'code_field.dart';

/// Double authentification activée : état, codes de secours restants,
/// régénération et désactivation (qui demande un code de l'application).
class const ActiveStep({
  super.key,
  required final TwoFactorStatus status,
  required final bool busy,
  required final VoidCallback onRegenerate,
  required final Future<String?> Function(String code) onDisable,
}) extends StatefulWidget {
  @override
  State<ActiveStep> createState() => _ActiveStepState();
}

class _ActiveStepState() extends State<ActiveStep> {
  final _code = TextEditingController();
  bool _asking = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _cancel() => setState(() {
    _asking = false;
    _error = null;
    _code.clear();
  });

  Future<void> _disable() async {
    if (widget.busy) return;
    if (!sixDigits.hasMatch(_code.text)) {
      setState(() => _error = 'Saisissez un code valide à 6 chiffres.');
      return;
    }
    setState(() => _error = null);
    final error = await widget.onDisable(_code.text);
    if (!mounted) return;
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final since = status.enabledAt;
    final low = status.backupCodesRemaining <= 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheCard(
          child: Row(
            spacing: 12,
            children: [
              const PlancheIconTile(icon: PlancheIcons.checkmarkShieldFill),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Double authentification activée',
                      style: PlancheText.t1,
                    ),
                    if (since != null)
                      Text(
                        'Depuis le ${AccountDates.day(since)}',
                        style: PlancheText.t2,
                      ),
                  ],
                ),
              ),
              const PlancheBadge(label: 'Activée', tone: PlancheTone.ok),
            ],
          ),
        ),
        PlancheList(
          children: [
            const PlancheRow(
              title: 'Application d’authentification',
              subtitle: 'Code à 6 chiffres à chaque connexion',
              icon: PlancheIcons.qrcode,
            ),
            PlancheRow(
              title: 'Codes de secours',
              subtitle:
                  '${status.backupCodesRemaining} codes restants sur ${status.backupCodesTotal}',
              icon: PlancheIcons.docText,
              iconTone: low ? PlancheTone.warning : PlancheTone.info,
              trailing: PlancheTextButton(
                label: 'Régénérer',
                small: true,
                onPressed: widget.busy ? null : widget.onRegenerate,
              ),
            ),
          ],
        ),
        if (_asking)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const Text(
                'Pour désactiver la double authentification, saisissez un code de votre application.',
                style: PlancheText.t2,
              ),
              CodeField(
                controller: _code,
                error: _error,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _disable(),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: PlancheGhostButton(
                      label: 'Annuler',
                      underline: false,
                      onPressed: widget.busy ? null : _cancel,
                    ),
                  ),
                  Expanded(
                    child: PlancheButton(
                      label: 'Désactiver',
                      tone: PlancheButtonTone.danger,
                      loading: widget.busy,
                      expanded: true,
                      onPressed: _disable,
                    ),
                  ),
                ],
              ),
            ],
          )
        else
          Center(
            child: PlancheTextButton(
              label: 'Désactiver la double authentification',
              tone: PlancheTextTone.danger,
              onPressed: () => setState(() => _asking = true),
            ),
          ),
      ],
    );
  }
}
