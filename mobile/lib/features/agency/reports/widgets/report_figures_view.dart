import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_kpi_grid.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/report_figures.dart';
import 'report_bars.dart';
import 'report_table.dart';

AgTone _badgeTone(FigureTone tone) => switch (tone) {
  FigureTone.ok => AgTone.ok,
  FigureTone.error => AgTone.error,
  FigureTone.warn => AgTone.warn,
  FigureTone.info => AgTone.info,
  FigureTone.neutral => AgTone.neutral,
};

Color _kpiColor(FigureTone tone) => switch (tone) {
  FigureTone.ok => AgC.ok,
  FigureTone.error => AgC.error,
  FigureTone.warn => AgC.warn,
  FigureTone.info => AgC.accentDark,
  FigureTone.neutral => AgC.text,
};

/// Corps d'un rapport : carte de titre, chiffres clés, histogramme, détail.
class const ReportFiguresView({
  super.key,
  required final ReportFigures figures,
  final Widget? periodControl,
  final List<Widget> notes = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AgLayout.gap,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 12,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      figures.title,
                      style: AgText.title.copyWith(fontSize: 13),
                    ),
                  ),
                ),
                if (figures.badge case final badge?)
                  AgBadge(label: badge, tone: _badgeTone(figures.badgeTone)),
              ],
            ),
            Text(figures.subtitle, style: AgText.caption),
            ?periodControl,
            ...notes,
          ],
        ),
        AgKpiGrid(
          kpis: [
            for (final kpi in figures.kpis)
              AgKpi(
                label: kpi.label,
                value: kpi.value,
                color: _kpiColor(kpi.tone),
              ),
          ],
        ),
        if (figures.bars.isNotEmpty)
          ReportBars(bars: figures.bars, label: figures.barsLabel),
        AgSection(
          title: 'Détail',
          rule: false,
          trailing: Text(figures.unit, style: AgText.caption),
        ),
        ReportTable(
          columns: figures.columns,
          rows: figures.rows,
          footer: figures.footer,
        ),
      ],
    );
  }
}
