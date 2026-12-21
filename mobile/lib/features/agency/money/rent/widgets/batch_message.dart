import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/rent_batches.dart';

class const BatchMessage({super.key, required final BatchReport report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failed = report.failures.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineMessage(
          message: report.summary,
          tone: failed ? PillTone.warning : PillTone.success,
        ),
        for (final failure in report.failures) ...[
          const SizedBox(height: AppSpacing.xs),
          InlineMessage(message: failure.error),
        ],
      ],
    );
  }
}

class const ListNotices({
  super.key,
  required final bool truncated,
  required final bool directoryFailed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      if (truncated)
        const InlineMessage(
          message: 'Liste partielle : les 1 000 premières lignes sont affichées. Affinez le filtre ou la période.',
          tone: PillTone.warning,
        ),
      if (directoryFailed)
        const InlineMessage(
          message: 'Les noms des locataires n’ont pas pu être chargés : tirez pour actualiser.',
          tone: PillTone.warning,
        ),
    ],
  );
}
