import 'package:flutter/material.dart';

import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import 'installment_status.dart';

/// Carte d'une échéance : mois, statuts, période, références, montants,
/// total et, si partielle, payé / reste.
class const InstallmentCard({
  super.key,
  required final Installment installment,
  required final VoidCallback onOpen,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final i = installment;
    final month = SpDates.monthYear(i.periodStart);
    final reference = i.receipt ?? i.notice;
    final remaining = i.remaining;
    final paid = i.paid;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Ouvrir $month',
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 5,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        const Icon(
                          SpIcons.receipt,
                          size: 16,
                          color: HomeColors.accentDark,
                        ),
                        Expanded(
                          child: Text(
                            month,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SpText.strong,
                          ),
                        ),
                        Flexible(
                          flex: 2,
                          child: StatusLine(parts: [i.statusPart, ?i.latePart]),
                        ),
                      ],
                    ),
                    Text(
                      '${SpDates.full(i.periodStart)} – ${SpDates.full(i.periodEnd)}',
                      style: SpText.tiny,
                    ),
                    if (reference != null)
                      KvLine(
                        label: i.receipt != null
                            ? 'Quittance'
                            : 'Appel de loyer',
                        value: reference.number,
                        strong: false,
                      ),
                    KvLine(label: 'Loyer', value: i.rent.text, strong: false),
                    KvLine(
                      label: 'Provision pour charges',
                      value: i.charges.text,
                      strong: false,
                    ),
                    const SizedBox(
                      height: 1,
                      child: ColoredBox(color: SpColors.line),
                    ),
                    Row(
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            fontWeight: FontWeight.w800,
                            color: HomeColors.text,
                          ),
                        ),
                        const Spacer(),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              i.total.text,
                              style: SpText.amount.copyWith(
                                fontSize: 16,
                                color: i.kind == InstallmentKind.paid
                                    ? HomeColors.accentDark
                                    : HomeColors.text,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (i.kind == InstallmentKind.partial ||
                        (i.kind == InstallmentKind.late &&
                            paid != null &&
                            paid.minor > 0))
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          Flexible(
                            child: _Amount(
                              label: 'Payé',
                              value: paid?.text ?? '—',
                              color: SpColors.okDark,
                            ),
                          ),
                          Flexible(
                            child: _Amount(
                              label: 'Reste',
                              value: remaining?.text ?? '—',
                              color: HomeColors.error,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SpIconButton(
          icon: SpIcons.menu,
          label: 'Actions pour $month',
          onPressed: onMore,
        ),
      ],
    );
  }
}

class const _Amount({
  required final String label,
  required final String value,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label ',
          style: const TextStyle(color: HomeColors.muted),
        ),
        TextSpan(
          text: value,
          style: TextStyle(fontWeight: FontWeight.w600, color: color),
        ),
      ],
    ),
    style: const TextStyle(fontSize: 12, height: 17 / 12),
  );
}
