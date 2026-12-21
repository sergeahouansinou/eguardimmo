import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';

/// Codes de secours : montrés une seule fois, jamais relus depuis l'API.
class const RecoveryCodesCard({
  super.key,
  required final List<String> codes,
  required final VoidCallback onDone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Codes de secours'),
        const InlineMessage(
          tone: PillTone.warning,
          message: 'Notez-les maintenant en lieu sûr : ils ne seront plus affichés. Chacun ne sert qu’une fois.',
        ),
        const SizedBox(height: AppSpacing.md),
        RuledGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final code in codes)
                    SelectableText(
                      code,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Copier les codes',
          style: AppButtonStyle.outline,
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: codes.join('\n')));
            messenger.showSnackBar(
              const SnackBar(content: Text('Codes copiés.')),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(label: 'J’ai noté mes codes', onPressed: onDone),
      ],
    );
  }
}
