import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_entry.dart';
import 'finance_format.dart';
import 'finance_kit.dart';

Color payoutColor(PayoutPhase phase) => switch (phase) {
  PayoutPhase.pending => HomeColors.accentDark,
  PayoutPhase.paid => SpColors.okDark,
  PayoutPhase.returned => HomeColors.error,
};

String payoutDateLabel(PayoutEntry entry) {
  final date = entry.date;
  if (date == null) return '';
  final text = FinanceFormat.fullDate(date);
  return switch (entry.phase) {
    PayoutPhase.pending => 'Prévu le $text',
    PayoutPhase.paid => 'Versé le $text',
    PayoutPhase.returned => 'Exécuté le $text',
  };
}

String payoutAccountLabel(PayoutEntry entry) {
  final last4 = entry.bankLast4;
  final parts = [if (last4 != null) 'Compte •••• $last4', ?entry.agencyName];
  return parts.join(' · ');
}

/// Carte d'un virement dans la liste (planche 203).
class const PayoutCard({
  super.key,
  required final PayoutEntry entry,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = entry.date;
    final dateLabel = payoutDateLabel(entry);
    final account = payoutAccountLabel(entry);
    return Semantics(
      container: true,
      label: 'Virement ${entry.number}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: Text(
                    '# ${entry.number}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 14 / 12,
                      color: HomeColors.text2,
                    ),
                  ),
                ),
                FinanceTag(
                  label: entry.phase.label,
                  color: payoutColor(entry.phase),
                ),
              ],
            ),
            Text(
              entry.amount.text,
              style: const TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            if (dateLabel.isNotEmpty)
              _Detail(icon: FinanceIcons.transfer, text: dateLabel),
            if (account.isNotEmpty) _Detail(icon: SpIcons.pay, text: account),
            if (entry.phase == PayoutPhase.returned) const _ReturnedNote(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    date == null ? '' : Formatters.monthYear(date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.tiny,
                  ),
                ),
                SpIconButton(
                  icon: SpIcons.open,
                  label: 'Voir le virement ${entry.number}',
                  color: HomeColors.accent,
                  onPressed: onOpen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Detail({required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 3),
        child: ExcludeSemantics(
          child: Icon(icon, size: 14, color: HomeColors.muted),
        ),
      ),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            height: 20 / 12,
            color: HomeColors.text2,
          ),
        ),
      ),
    ],
  );
}

class const _ReturnedNote() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const NoteLine(
    icon: FinanceIcons.returned,
    text: 'Retourné par la banque : le montant est revenu sur votre compte mandant et sera repris au virement suivant.',
  );
}
