import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../models/new_payment_data.dart';
import '../models/payment_plan.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_parts.dart';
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

class const LeaseOptions({
  super.key,
  required final List<LeaseChoice> choices,
  required final String? selectedId,
  required final ValueChanged<LeaseChoice> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RegList(
    children: [
      for (final choice in choices)
        RegOptionRow(
          key: ValueKey(choice.lease.id),
          selected: choice.lease.id == selectedId,
          onPressed: () => onPick(choice),
          content: [
            Text(choice.lease.tenantLabel, style: RegText.strong(context)),
            if (choice.lease.unitLabel case final unit?)
              Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RegText.tertiary(context),
              ),
          ],
          trailing: Text(
            choice.hasRest ? choice.rest.text : 'À jour',
            style: RegText.secondary(context).copyWith(
              fontWeight: FontWeight.w600,
              color: (choice.hasRest ? RegTone.danger : RegTone.success).color(
                context.palette,
              ),
            ),
          ),
        ),
    ],
  );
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
