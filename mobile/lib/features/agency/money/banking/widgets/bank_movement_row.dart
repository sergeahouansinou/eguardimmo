import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_icon_chip.dart';
import '../../../org_ui/ag_style.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import 'bank_format.dart';

/// Ligne de la liste « Mouvements » (`.li`) : sens, libellé, date et compte,
/// montant signé et statut de pointage.
class const BankMovementRow({
  super.key,
  required final BankLine line,
  required final String accountName,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const _credit = IconData(0xf4ef, fontFamily: 'AuthIcons');
  static const _debit = IconData(0xf534, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final credit = line.direction == Direction.credit;
    final (statusLabel, tone) = _status();
    return Semantics(
      button: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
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
                        style: const TextStyle(
                          fontSize: 13,
                          height: 20 / 13,
                          fontWeight: FontWeight.w600,
                          color: AgC.text,
                        ),
                      ),
                      Text(
                        '${Formatters.dateLong(line.bookingDate)} · $accountName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.caption,
                      ),
                    ],
                  ),
                ),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 3,
                      children: [
                        Text(
                          movementAmount(line.amount, line.direction),
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w600,
                            color: credit ? AgC.text : AgC.error,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        AgBadge(label: statusLabel, tone: tone),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  (String, AgTone) _status() {
    final suggestion = line.suggestion;
    return switch (line.state) {
      LineState.unmatched when suggestion != null => (
        'Suggestion ${suggestion.confidence.shortLabel.toLowerCase()}',
        AgTone.info,
      ),
      LineState.unmatched => ('À pointer', AgTone.warn),
      LineState.matched => ('Pointé', AgTone.ok),
      LineState.ignored => ('Ignoré', AgTone.neutral),
    };
  }
}
