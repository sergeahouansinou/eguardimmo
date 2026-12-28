import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../models/payment_plan.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_style.dart';
import 'rent_text.dart';

class const QuickFillStrip({
  super.key,
  required final bool canFill,
  required final VoidCallback onExactBalance,
  required final String? message,
  required final VoidCallback onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Semantics(
          container: true,
          label: 'Remplir plus vite',
          child: RegChips(
            children: [
              RegChip(
                label: 'Solde exact',
                onPressed: canFill ? onExactBalance : () {},
              ),
            ],
          ),
        ),
        if (message case final text?)
          Semantics(
            liveRegion: true,
            child: Row(
              spacing: 6,
              children: [
                Icon(RentIcons.checkRound, size: 14, color: p.primary),
                Expanded(child: Text(text, style: RegText.secondary(context))),
                RegButton(
                  label: 'Annuler',
                  kind: RegButtonKind.text,
                  onPressed: onUndo,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class const PlanPreview({
  super.key,
  required final List<PlanLine> lines,
  required final String currency,
  required final String Function(int minor) format,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shown = lines.take(PaymentPlan.shownLines).toList();
    final hidden = lines.skip(PaymentPlan.shownLines).toList();
    Color tone(PlanKind kind) => switch (kind) {
      PlanKind.settled => RegTone.success.color(p),
      PlanKind.partial => RegTone.warning.color(p),
      PlanKind.advance => RegTone.info.color(p),
    };
    Widget row(String label, String tag, String amount, Color color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 8,
        children: [
          Expanded(child: Text(label, style: RegText.secondary(context))),
          if (tag.isNotEmpty) Text(tag, style: RegText.tertiary(context)),
          Text(
            amount,
            style: RegText.secondary(context)
                .copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Imputation · la plus ancienne d’abord',
                style: RegText.label(context),
              ),
            ),
            for (final line in shown)
              row(
                line.installment == null
                    ? 'Avance sur le bail'
                    : RentText.period(
                        line.installment!.periodStart,
                        line.installment!.periodEnd,
                      ),
                line.kind.label,
                format(line.minor),
                tone(line.kind),
              ),
            if (hidden.isNotEmpty)
              row(
                '… et ${hidden.length} autre${hidden.length > 1 ? 's' : ''} échéance${hidden.length > 1 ? 's' : ''}',
                '',
                format(hidden.fold(0, (sum, line) => sum + line.minor)),
                RegTone.success.color(p),
              ),
          ],
        ),
      ),
    );
  }
}
