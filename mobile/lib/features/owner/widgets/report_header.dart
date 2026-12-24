import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/report_detail.dart';
import 'finance_format.dart';
import 'finance_kit.dart';

/// En-tête de la fiche d'un relevé : statut, net reversé, période et PDF.
class const ReportHeader({
  super.key,
  required final ReportDetail report,
  required final bool busy,
  required final VoidCallback onDownload,
}) extends StatelessWidget {
  static const _t3 = TextStyle(
    fontSize: 11,
    height: 14 / 11,
    color: HomeColors.muted,
  );

  @override
  Widget build(BuildContext context) {
    final summary = report.summary;
    final published = summary.publishedAt;
    final details = [
      FinanceFormat.periodText(summary.periodStart, summary.periodEnd),
      ?summary.agencyName,
      if (published != null)
        'publié le ${FinanceFormat.fullDate(published.toLocal())}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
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
                    label: summary.status.label,
                    color: summary.isSuperseded
                        ? HomeColors.muted
                        : SpColors.okDark,
                    icon: summary.isSuperseded ? null : FinanceIcons.published,
                  ),
                  Flexible(child: Text(summary.number, style: _t3)),
                ],
              ),
              Text(
                summary.totals.payout.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  height: 36 / 30,
                  fontWeight: FontWeight.w700,
                  color: SpColors.okDark,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Net reversé · ${FinanceFormat.month(summary.periodStart)}',
                style: SpText.support,
              ),
              Text(details, textAlign: TextAlign.center, style: _t3),
            ],
          ),
        ),
        SpButton(
          label: 'Télécharger le PDF',
          icon: SpIcons.download,
          onPressed: busy ? null : onDownload,
        ),
      ],
    );
  }
}

/// Carte de synthèse du relevé : soldes, produits, charges et net reversé.
class const ReportSynthesis({super.key, required final ReportDetail report})
    extends StatelessWidget {
  String get _feeLabel {
    final rate = report.feeRatePercent;
    if (rate == null) return 'Honoraires de gestion (HT)';
    final text = NumberFormat('0.00', Formatters.locale).format(rate);
    return 'Honoraires de gestion ($text % HT)';
  }

  @override
  Widget build(BuildContext context) {
    final totals = report.summary.totals;
    final payoutDate = report.payoutDate;
    return FinanceCard(
      child: Column(
        children: [
          FinanceKv(label: 'Solde d’ouverture', value: totals.opening.text),
          FinanceKv(
            label: 'Loyers encaissés',
            value: FinanceFormat.plus(totals.collected),
            valueColor: SpColors.okDark,
          ),
          FinanceKv(
            label: _feeLabel,
            value: FinanceFormat.outflow(report.feesBeforeTax),
            valueColor: HomeColors.error,
          ),
          FinanceKv(
            label: 'TVA sur honoraires',
            value: FinanceFormat.outflow(report.feesTax),
            valueColor: HomeColors.error,
          ),
          FinanceKv(
            label: 'Travaux imputés',
            value: FinanceFormat.outflow(totals.works),
            valueColor: HomeColors.error,
          ),
          FinanceKv(label: 'Ajustements', value: totals.adjustments.text),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: Text(
                    payoutDate == null
                        ? 'Net reversé'
                        : 'Net reversé le ${FinanceFormat.dayMonth(payoutDate)}',
                    style: SpText.strong,
                  ),
                ),
                Text(totals.payout.text, style: SpText.amount),
              ],
            ),
          ),
          FinanceKv(label: 'Solde de clôture', value: totals.closing.text),
        ],
      ),
    );
  }
}
