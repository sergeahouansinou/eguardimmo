import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/openable_debt.dart';
import 'case_sections.dart';
import 'debt_widgets.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Une créance à cocher : case, intitulé, échéance et retard, montant dû. Une
/// créance déjà suivie dans un dossier n'est pas sélectionnable.
class const DebtCheckRow({
  super.key,
  required final OpenableDebt debt,
  required final bool checked,
  required final bool locked,
  required final bool showLease,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final receivable = debt.receivable;
    final late = receivable.daysOverdue;
    final sub = [
      'Échue le ${recoveryDay(receivable.dueDate)}',
      if (late > 0) daysLate(late),
      if (showLease) debt.leaseReference,
    ].join(' · ');
    final label = caseReceivableTitle(receivable);
    return Semantics(
      container: true,
      checked: checked,
      enabled: !locked,
      inMutuallyExclusiveGroup: false,
      label: '$label, $sub, ${receivable.outstanding.text}',
      excludeSemantics: true,
      onTap: locked ? null : onToggle,
      child: Opacity(
        opacity: locked ? .55 : 1,
        child: InkWell(
          onTap: locked ? null : onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                spacing: 10,
                children: [
                  _Box(checked: checked),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodyLarge!
                              .copyWith(fontWeight: FontWeight.w500),
                        ),
                        Text(sub, style: RecoveryText.faint(context)),
                        if (debt.caseNumber case final number?)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.primarySoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Déjà en dossier $number',
                                  style: RecoveryText.faint(context).copyWith(
                                    color: p.onPrimarySoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    receivable.outstanding.text,
                    style: RecoveryText.figures(
                      Theme.of(context).textTheme.labelLarge!
                          .copyWith(color: p.onDangerSoft),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Box({required final bool checked}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked ? p.primary : p.surface,
        border: Border.all(
          color: checked ? p.primary : p.borderStrong,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: checked
          ? Icon(RecoveryIcons.check, size: 14, color: p.onPrimary)
          : null,
    );
  }
}
