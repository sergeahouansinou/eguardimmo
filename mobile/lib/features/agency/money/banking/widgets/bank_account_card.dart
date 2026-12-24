import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_icon_chip.dart';
import '../../../org_ui/ag_style.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/banking_overview.dart';
import 'bank_format.dart';

/// Compte bancaire de la synthèse (`.ac`) : bouton à bascule qui filtre les
/// mouvements ; solde bancaire et état du rapprochement.
class const BankAccountCard({
  super.key,
  required final BankAccount account,
  required final BankingOverview? overview,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const _trustIcon = IconData(0xf6fe, fontFamily: 'AuthIcons');
  static const _agencyIcon = IconData(0xf8b5, fontFamily: 'AuthIcons');

  @override
  Widget build(BuildContext context) {
    final trust = account.ledgerRole == LedgerRole.trustBank;
    final balance = overview?.bankBalance;
    final summary = overview;
    final toReconcile =
        summary != null &&
        (summary.counts.unmatched > 0 || !(summary.gap?.isZero ?? true));
    final last = account.lastReconciledOn;
    return Semantics(
      button: true,
      toggled: selected,
      label:
          '${account.label}, ${account.bankName ?? ''} '
          '${maskedAccount(account.last4)}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AgC.accent : Colors.transparent,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 10,
                children: [
                  AgIconChip(
                    icon: trust ? _trustIcon : _agencyIcon,
                    bare: true,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgText.title,
                        ),
                        Text(
                          [
                            ?account.bankName,
                            'IBAN ${maskedAccount(account.last4)}',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgText.caption,
                        ),
                      ],
                    ),
                  ),
                  AgBadgeSlot(
                    badge: AgBadge(
                      label: account.closed
                          ? 'Clôturé'
                          : ledgerRoleBadge(account.ledgerRole),
                      tone: account.closed
                          ? AgTone.neutral
                          : trust
                          ? AgTone.info
                          : AgTone.ok,
                    ),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Solde bancaire', style: AgText.tiny),
                        Text(
                          balance?.text ?? 'Indisponible',
                          style: TextStyle(
                            fontSize: balance == null ? 14 : 22,
                            height: 28 / 22,
                            fontWeight: FontWeight.w700,
                            color: balance == null ? AgC.muted : AgC.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 4,
                      children: [
                        if (overview != null && !account.closed)
                          AgBadge(
                            label: toReconcile ? 'À rapprocher' : 'Rapproché',
                            tone: toReconcile ? AgTone.warn : AgTone.ok,
                          ),
                        Text(
                          last == null
                              ? 'Jamais rapproché'
                              : 'Rapproché le ${Formatters.dateLong(last)}',
                          textAlign: TextAlign.end,
                          style: AgText.tiny,
                        ),
                      ],
                    ),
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
