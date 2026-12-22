import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/debt_row.dart';
import '../models/uncased_debts.dart';
import 'framed.dart';
import 'recovery_controls.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Bandeau des impayés sans dossier : mène à l'ouverture d'un dossier.
class const DebtBanner({
  super.key,
  required final LoadState<DebtBook> state,
  required final VoidCallback onRetry,
  final VoidCallback? onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final book = state.dataOrNull;
    final summary = book == null ? null : UncasedDebts.of(book);
    final failure = switch (state) {
      Failed<DebtBook>(:final message) when book == null => message,
      _ => null,
    };
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      button: onOpen != null && summary != null,
      child: FramedBox(
        child: InkWell(
          onTap: summary == null ? null : onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    RecoveryIcons.alert,
                    size: 20,
                    color: p.onDangerSoft,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (summary != null)
                        Text(
                          '${plural(summary.tenants, 'locataire', 'locataires')}'
                          ' · ${summary.total.text}',
                          style: RecoveryText.figures(
                            theme.textTheme.labelLarge!,
                          ),
                        )
                      else if (failure != null)
                        Text(failure, style: RecoveryText.muted(context))
                      else
                        const _Placeholder(),
                      Text(
                        'Impayés sans dossier de recouvrement',
                        style: RecoveryText.muted(context),
                      ),
                    ],
                  ),
                ),
                if (failure != null)
                  TextAction(label: 'Réessayer', onPressed: onRetry)
                else if (summary != null && onOpen != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Icon(
                      RecoveryIcons.chevron,
                      size: 16,
                      color: p.textSubtle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Placeholder() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: SizedBox(
      width: 120,
      height: 14,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    ),
  );
}
