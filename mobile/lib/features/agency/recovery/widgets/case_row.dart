import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/case_summary.dart';
import 'recovery_controls.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Une ligne de la liste des dossiers : numéro et phase, locataire et bail,
/// montant dû, date d'ouverture, nombre de créances et d'actions.
class const CaseRow({
  super.key,
  required final CaseSummary summary,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = summary.recoveryCase;
    final status = listStatusBadge(item.status);
    final owed = item.outstanding.minor > 0;
    final who = [?item.debtorName, ?item.leaseReference].join(' · ');
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  Text(item.number, style: RecoveryText.strongSmall(context)),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      if (status != null) ...[
                        BadgeText(label: status.label, tone: status.tone),
                        Text(
                          '·',
                          style: RecoveryText.muted(
                            context,
                          ).copyWith(color: p.textSubtle.withValues(alpha: .6)),
                        ),
                      ],
                      BadgeText(
                        label: summary.phase.label,
                        tone: phaseTone(summary.phase),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      RecoveryIcons.person,
                      size: 14,
                      color: p.textSubtle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      who.isEmpty ? 'Locataire non renseigné' : who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RecoveryText.muted(context),
                    ),
                  ),
                ],
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text('Dû :', style: RecoveryText.muted(context)),
                  amountText(
                    context,
                    item.outstanding.text,
                    color: owed ? p.onDangerSoft : p.onSuccessSoft,
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xxs,
                children: [
                  Text(
                    'Ouvert le ${recoveryDay(item.openedOn)}',
                    style: RecoveryText.faint(context),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      _Count(
                        icon: RecoveryIcons.receivables,
                        text: plural(item.itemsCount, 'créance', 'créances'),
                      ),
                      _Count(
                        icon: RecoveryIcons.actions,
                        text: plural(summary.actsCount, 'action', 'actions'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Count({required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 12, color: p.textSubtle)),
        Text(text, style: RecoveryText.faint(context)),
      ],
    );
  }
}
