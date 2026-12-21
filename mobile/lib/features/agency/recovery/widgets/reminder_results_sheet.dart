import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/debt_row.dart';
import '../models/recovery_case.dart';

/// Bilan d'un envoi de relances : un résultat par locataire, jamais un
/// succès global qui masquerait les relances non parties.
Future<void> showReminderResults(
  BuildContext context,
  List<ReminderResult> results,
  List<DebtRow> rows,
) => showAppSheet<void>(
  context,
  builder: (sheetContext) {
    final names = {
      for (final row in rows) '${row.leaseId}|${row.partyId}': row.partyName,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Bilan des relances',
          style: Theme.of(sheetContext).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        RuledFacts(
          children: [
            for (final result in results)
              KeyValueRow(
                label:
                    names['${result.leaseId}|${result.partyId}'] ?? 'Locataire',
                value: result.outcome.label,
                tone: result.outcome.sent ? PillTone.success : PillTone.warning,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Fermer',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ],
    );
  },
);
