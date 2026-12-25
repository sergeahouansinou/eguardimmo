import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/report_figures.dart';

/// Tableau de détail (`.card.flat`) : en-tête grisé, lignes séparées d'un
/// filet, pied en gras. Les colonnes de chiffres se réduisent plutôt que de
/// déborder ; le texte libre passe à la ligne.
class const ReportTable({
  super.key,
  required final List<FigureColumn> columns,
  required final List<FigureRow> rows,
  required final FigureRow footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: agFrame(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Line(
              columns: columns,
              row: FigureRow([for (final column in columns) column.label]),
              background: AgC.surface,
              style: TextStyle(
                fontSize: 11,
                height: 16 / 11,
                fontWeight: FontWeight.w600,
                color: AgC.muted,
              ),
              header: true,
            ),
            for (final row in rows)
              _Line(columns: columns, row: row, ruled: true),
            _Line(
              columns: columns,
              row: footer,
              background: EgBrightness.pick(
                const Color(0xFFF1F6F7),
                EgTokens.darkBgMuted,
              ),
              bold: true,
              ruled: true,
            ),
          ],
        ),
      ),
    );
  }
}

class const _Line({
  required final List<FigureColumn> columns,
  required final FigureRow row,
  final Color? background,
  final TextStyle? style,
  final bool bold = false,
  final bool ruled = false,
  final bool header = false,
}) extends StatelessWidget {
  static Color _color(FigureTone tone) => switch (tone) {
    FigureTone.ok => AgC.ok,
    FigureTone.error => AgC.error,
    FigureTone.warn => AgC.warn,
    FigureTone.info => AgC.accentDark,
    FigureTone.neutral => AgC.text,
  };

  @override
  Widget build(BuildContext context) {
    final base =
        style ??
        TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: AgC.text,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final cells = <Widget>[];
    for (var i = 0; i < columns.length; i++) {
      final column = columns[i];
      final text = i < row.cells.length ? row.cells[i] : '';
      final color = header ? base.color : _color(row.toneAt(i));
      final cell = column.end
          ? FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                text,
                maxLines: 1,
                textAlign: TextAlign.end,
                style: base.copyWith(color: color),
              ),
            )
          : Text(text, style: base.copyWith(color: color));
      cells.add(
        column.width != null
            ? SizedBox(width: column.width, child: cell)
            : Expanded(flex: (column.flex * 10).round(), child: cell),
      );
    }
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: background,
          border: ruled ? Border(top: BorderSide(color: AgC.line)) : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 6,
          children: cells,
        ),
      ),
    );
  }
}
