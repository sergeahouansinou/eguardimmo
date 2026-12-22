import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_account.dart';
import '../models/payout_entry.dart';
import 'finance_format.dart';
import 'finance_kit.dart';

/// Bloc « Prochain virement » : date, montant et honoraires prélevés.
class const NextPayoutCard({super.key, required final NextPayout next})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final date = next.date;
    if (date == null) return const SizedBox.shrink();
    final net = next.net;
    final fees = next.fees;
    final notice = next.notice;
    return FinanceCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        spacing: 12,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(right: BorderSide(color: SpColors.line)),
            ),
            child: SizedBox(
              width: 48,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${date.day}',
                      style: const TextStyle(
                        fontSize: 18,
                        height: 22 / 18,
                        fontWeight: FontWeight.w800,
                        color: HomeColors.accentDark,
                      ),
                    ),
                    Text(
                      FinanceFormat.dayMonth(date).split(' ').last,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        color: HomeColors.accentDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prochain virement', style: SpText.tiny),
                if (net != null) Text(net.text, style: SpText.strong),
                if (fees != null)
                  Text(
                    'Honoraires prélevés : ${fees.text}',
                    style: SpText.support.copyWith(color: HomeColors.text2),
                  ),
                if (notice != null) Text(notice, style: SpText.support),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte-bouton du compte de versement.
class const PayoutAccountCard({
  super.key,
  required final PayoutAccount account,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final last4 = account.currentLast4;
    final since = account.activeSince;
    final pending = account.liveRequest?.status == PayoutRequestStatus.pending;
    final subtitle = pending
        ? 'Changement en attente de validation par l’agence'
        : since != null
        ? 'Actif depuis le ${FinanceFormat.longDate(since)}'
        : 'Aucun compte actif';
    return FinanceCard(
      onTap: onTap,
      semanticLabel: 'Compte de versement',
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          const ExcludeSemantics(
            child: Icon(SpIcons.pay, size: 24, color: HomeColors.accentDark),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last4 == null
                      ? 'Compte de versement'
                      : 'Compte de versement •••• $last4',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 20 / 13,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
                Text(subtitle, style: SpText.tiny),
              ],
            ),
          ),
          const ExcludeSemantics(
            child: Icon(SpIcons.chevron, size: 16, color: HomeColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Nombre de virements versés et total versé.
class const PayoutStatsCard({
  super.key,
  required final int count,
  required final Money? total,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FinanceCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(
            flex: 10,
            child: _Stat(label: 'Virements', value: '$count'),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: SpColors.line),
          Expanded(
            flex: 14,
            child: _Stat(label: 'Total versé', value: total?.text ?? '—'),
          ),
        ],
      ),
    ),
  );
}

class const _Stat({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: SpText.tiny),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 20,
            height: 26 / 20,
            fontWeight: FontWeight.w600,
            color: HomeColors.text,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );
}
