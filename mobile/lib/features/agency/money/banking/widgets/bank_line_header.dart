import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_icon_chip.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_style.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import 'bank_format.dart';

/// Carte d'en-tête du mouvement (`.card.bar`) : tiers, date et compte,
/// statut, montant, libellé et référence bancaire.
class const BankLineHeader({
  super.key,
  required final BankLine line,
  required final BankAccount? account,
}) extends StatelessWidget {
  static const _credit = IconData(0xf4ef, fontFamily: 'AuthIcons');
  static const _debit = IconData(0xf534, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final credit = line.direction == Direction.credit;
    final (statusLabel, tone) = switch (line.state) {
      LineState.unmatched => ('À pointer', AgTone.warn),
      LineState.matched => ('Pointé', AgTone.ok),
      LineState.ignored => ('Ignoré', AgTone.neutral),
    };
    final bank = account;
    final where = bank == null
        ? null
        : '${ledgerShortName(bank.ledgerRole)} ${maskedAccount(bank.last4)}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: agFrame(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 10,
            children: [
              AgIconChip(
                icon: credit ? _credit : _debit,
                tone: credit ? AgTone.info : AgTone.neutral,
                bare: true,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.title,
                    ),
                    Text(
                      [
                        Formatters.dateLong(line.bookingDate),
                        ?where,
                      ].join(' · '),
                      style: AgText.caption,
                    ),
                  ],
                ),
              ),
              AgBadgeSlot(
                badge: AgBadge(label: statusLabel, tone: tone),
                maxWidth: 90,
              ),
            ],
          ),
          Text(
            movementAmount(line.amount, line.direction),
            style: TextStyle(
              fontSize: 24,
              height: 30 / 24,
              fontWeight: FontWeight.w700,
              color: credit ? AgC.text : AgC.error,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          AgKv(label: 'Libellé', value: line.label, ruled: false),
          if (line.bankReference case final reference?)
            AgKv(label: 'Référence bancaire', value: reference, ruled: false),
          if (line.ignoreReason case final reason?)
            AgKv(label: 'Motif', value: reason.label, ruled: false),
        ],
      ),
    );
  }
}
