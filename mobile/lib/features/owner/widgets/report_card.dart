import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/report_summary.dart';
import 'finance_format.dart';
import 'finance_kit.dart';

/// Carte d'un relevé dans la liste (planche 201).
class const ReportCard({
  super.key,
  required final ReportSummary report,
  required final String? replacedBy,
  required final bool busy,
  required final VoidCallback onOpen,
  required final void Function(Rect? origin) onDownload,
}) extends StatelessWidget {
  static const _muted = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: HomeColors.muted,
  );

  String get _note {
    if (replacedBy != null) return ' · remplacé par $replacedBy';
    if (report.isRectification) return ' · rectificatif';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final totals = report.totals;
    final month = Formatters.monthYear(report.periodStart);
    return Semantics(
      container: true,
      label: 'Relevé de $month',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: Text(
                    month,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.amount,
                  ),
                ),
                Flexible(
                  flex: 2,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 4,
                    runSpacing: 2,
                    children: [
                      if (report.isNew)
                        const FinanceTag(
                          label: 'Nouveau',
                          color: HomeColors.accentDark,
                        ),
                      FinanceTag(
                        label: report.status.label,
                        color: report.isSuperseded
                            ? HomeColors.muted
                            : SpColors.okDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Text(
              FinanceFormat.periodText(report.periodStart, report.periodEnd),
              style: _muted,
            ),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Réf : '),
                  TextSpan(
                    text: report.number,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
                  ),
                  TextSpan(text: _note),
                ],
              ),
              style: _muted,
            ),
            _Line('Loyers encaissés', totals.collected.text),
            _Line(
              'Honoraires de gestion (TTC)',
              FinanceFormat.outflow(totals.fees),
            ),
            _Line('Travaux imputés', FinanceFormat.outflow(totals.works)),
            _Total(totals.payout.text),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                SpIconButton(
                  icon: SpIcons.open,
                  label: 'Ouvrir le relevé de $month',
                  color: HomeColors.accent,
                  onPressed: onOpen,
                ),
                Builder(
                  builder: (context) => SpIconButton(
                    icon: SpIcons.download,
                    label: 'Télécharger le relevé de $month en PDF',
                    onPressed: busy
                        ? null
                        : () => onDownload(originOf(context)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Line(final String label, final String value)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              height: 20 / 13,
              color: HomeColors.muted,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            height: 20 / 13,
            fontWeight: FontWeight.w600,
            color: HomeColors.text,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class const _Total(final String amount) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: SpColors.line)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 8,
        children: [
          const Flexible(
            child: Text(
              'Net reversé',
              style: TextStyle(
                fontSize: 12,
                height: 20 / 12,
                fontWeight: FontWeight.w700,
                color: HomeColors.text,
              ),
            ),
          ),
          Flexible(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(amount, style: SpText.amount),
            ),
          ),
        ],
      ),
    ),
  );
}
