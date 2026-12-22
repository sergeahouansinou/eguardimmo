import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../utils/sensitive_clipboard.dart';
import '../security/check_row.dart';
import 'recovery_code_grid.dart';

/// Étape 3 : codes de secours, affichés une seule fois, à conserver avant de
/// terminer. Les codes ne sont gardés que dans l'état de l'écran.
class const CodesStep({
  super.key,
  required final List<String> codes,
  required final bool regenerated,
  required final VoidCallback onFinish,
}) extends StatefulWidget {
  @override
  State<CodesStep> createState() => _CodesStepState();
}

class _CodesStepState() extends State<CodesStep> {
  bool _saved = false;
  bool _tried = false;

  void _finish() {
    if (!_saved) {
      setState(() => _tried = true);
      return;
    }
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final codes = widget.codes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 12,
              children: [
                const PlancheIconTile(
                  icon: PlancheIcons.exclamationmarkTriangle,
                  tone: PlancheTone.warning,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Codes de secours', style: PlancheText.t1),
                      Text(
                        '${codes.length} codes à usage unique. Conservez-les hors de votre téléphone.',
                        style: PlancheText.t2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            RecoveryCodeGrid(codes: codes),
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheTextButton(
                label: 'Copier les codes',
                icon: PlancheIcons.docOnDoc,
                iconFirst: true,
                small: true,
                onPressed: () async {
                  await SensitiveClipboard.copy(codes.join('\n'));
                  if (context.mounted) {
                    showPlancheToast(context, 'Codes de secours copiés');
                  }
                },
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            CheckRow(
              value: _saved,
              onChanged: (value) => setState(() => _saved = value),
              label: 'J’ai conservé mes codes de secours en lieu sûr',
            ),
            if (_tried && !_saved)
              const Text(
                'Confirmez avoir conservé vos codes pour terminer.',
                style: PlancheText.error,
              ),
            PlancheButton(
              label: widget.regenerated ? 'Terminer' : 'Terminer l’activation',
              expanded: true,
              onPressed: _finish,
            ),
          ],
        ),
      ],
    );
  }
}
