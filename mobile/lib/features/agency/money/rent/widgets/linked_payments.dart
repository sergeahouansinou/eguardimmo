import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../models/rent_payment.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';
import 'rent_text.dart';

class const LinkedPaymentRow({
  super.key,
  required final RentPayment payment,
  required final bool canCancel,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dead = payment.isCancelled;
    final sub = RentText.joined([
      payment.method.label,
      Formatters.dateLong(payment.receivedOn),
      payment.reference,
    ]);
    return Row(
      spacing: 10,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dead ? p.surfaceMuted : p.primarySoft,
          ),
          child: SizedBox.square(
            dimension: 36,
            child: Icon(
              dead ? RentIcons.cancel : RentIcons.checkRound,
              size: 18,
              color: dead ? p.textSubtle : p.primary,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                payment.amount.text,
                style: RegText.strong(context).copyWith(
                  decoration: dead ? TextDecoration.lineThrough : null,
                  color: dead ? p.textSubtle : null,
                ),
              ),
              Text(sub, style: RegText.tertiary(context)),
            ],
          ),
        ),
        if (!dead && canCancel && payment.canCancel)
          RegButton(
            label: 'Annuler',
            kind: RegButtonKind.dangerText,
            onPressed: onCancel,
          ),
        if (dead) const BadgeText(label: 'Annulé', tone: RegTone.neutral),
      ],
    );
  }
}
