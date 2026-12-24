import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_entry.dart';
import '../viewmodels/payout_viewmodel.dart';
import '../widgets/finance_format.dart';
import '../widgets/finance_kit.dart';
import '../widgets/payout_card.dart';
import '../widgets/payout_timeline.dart';

/// Écran 204 : fiche d'un virement.
class const OwnerPayoutScreen({super.key}) extends StatelessWidget {
  static const _t3 = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    color: HomeColors.muted,
  );

  static String _reversalOf(DateTime date) {
    final month = FinanceFormat.month(date);
    final elided = RegExp('^[aeiouéèêh]', caseSensitive: false).hasMatch(month);
    return elided ? 'Reversement d’$month' : 'Reversement de $month';
  }

  static List<TimelineStep> _steps(PayoutEntry entry) {
    final last4 = entry.bankLast4;
    final target = last4 == null
        ? 'sur le compte'
        : 'sur le compte •••• $last4';
    final date = entry.date;
    return [
      const TimelineStep(label: 'Reversement calculé', state: PayoutStep.done),
      const TimelineStep(
        label: 'Virement ordonné par l’agence',
        state: PayoutStep.done,
      ),
      switch (entry.phase) {
        PayoutPhase.paid => TimelineStep(
          label: 'Versé $target',
          state: PayoutStep.done,
          caption: date == null ? null : FinanceFormat.fullDate(date),
        ),
        PayoutPhase.pending => TimelineStep(
          label: 'Versement $target',
          state: PayoutStep.upcoming,
          caption: date == null
              ? null
              : 'Prévu le ${FinanceFormat.fullDate(date)}',
        ),
        PayoutPhase.returned => TimelineStep(
          label: 'Retourné par la banque',
          state: PayoutStep.failed,
          caption: date == null
              ? null
              : 'Exécuté le ${FinanceFormat.fullDate(date)}',
        ),
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PayoutViewModel>();
    return SpaceDetail(
      title: 'Virement',
      body: AsyncBody<PayoutEntry>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, entry) {
          final date = entry.date;
          final last4 = entry.bankLast4;
          final subtitle = [
            if (date != null) payoutDateLabel(entry),
            ?entry.agencyName,
          ].join(' · ');
          return SpScroll(
            gap: 12,
            onRefresh: viewModel.load,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 0, 4),
                child: Column(
                  spacing: 6,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6,
                      children: [
                        FinanceTag(
                          label: entry.phase.label,
                          color: payoutColor(entry.phase),
                          icon: entry.phase == PayoutPhase.paid
                              ? FinanceIcons.published
                              : null,
                        ),
                        Flexible(child: Text(entry.number, style: _t3)),
                      ],
                    ),
                    Text(
                      entry.amount.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        height: 36 / 30,
                        fontWeight: FontWeight.w700,
                        color: entry.phase == PayoutPhase.returned
                            ? HomeColors.error
                            : SpColors.okDark,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (date != null)
                      Text(_reversalOf(date), style: SpText.support),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, textAlign: TextAlign.center, style: _t3),
                  ],
                ),
              ),
              const FinanceHead(title: 'Suivi'),
              FinanceCard(
                padding: const EdgeInsets.all(12),
                child: PayoutTimeline(steps: _steps(entry)),
              ),
              const FinanceHead(title: 'Détail'),
              FinanceCard(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    FinanceRuledKv(label: 'Référence', value: entry.number),
                    FinanceRuledKv(label: 'Statut', value: entry.phase.label),
                    FinanceRuledKv(
                      label: 'Montant net',
                      value: entry.amount.text,
                      valueColor: SpColors.okDark,
                    ),
                    if (date != null)
                      FinanceRuledKv(
                        label: entry.phase == PayoutPhase.pending
                            ? 'Date prévue'
                            : 'Date d’exécution',
                        value: FinanceFormat.fullDate(date),
                      ),
                    if (last4 != null)
                      FinanceRuledKv(
                        label: 'Compte bénéficiaire',
                        value: '•••• $last4',
                      ),
                    FinanceRuledKv(
                      label: 'Bénéficiaire',
                      value: entry.mandantName ?? '—',
                      last: true,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
