import '../../../../core/models/money.dart';
import '../../../../core/utils/formatters.dart';
import 'finance_models.dart';
import 'report_detail.dart';
import 'report_enums.dart';
import 'report_format.dart';
import 'report_periods.dart';

enum FigureTone() {
  neutral,
  ok,
  error,
  warn,
  info,
}

enum BarShade() {
  accent,
  light,
  mid,
  danger,
}

class const FigureKpi(
  final String label,
  final String value, [
  final FigureTone tone = FigureTone.neutral,
]) {}

class const FigureBar(
  final String label,
  final double ratio, [
  final BarShade shade = BarShade.accent,
]) {}

/// Colonne du tableau de détail : largeur proportionnelle ([flex]) ou fixe.
class const FigureColumn(
  final String label, {
  final double flex = 1,
  final double? width,
  final bool end = true,
}) {}

class const FigureRow(
  final List<String> cells, [
  final List<FigureTone> tones = const [],
]) {
  FigureTone toneAt(int index) =>
      index < tones.length ? tones[index] : FigureTone.neutral;
}

/// Contenu d'un rapport prêt à afficher : chiffres clés, histogramme et
/// tableau. Tout est calculé à partir de la réponse du serveur ; aucun
/// montant n'est recalculé hors des totaux et des parts affichées.
class const ReportFigures({
  required final String title,
  required final String subtitle,
  required final String unit,
  required final List<FigureKpi> kpis,
  required final List<FigureBar> bars,
  required final String barsLabel,
  required final List<FigureColumn> columns,
  required final List<FigureRow> rows,
  required final FigureRow footer,
  final String? badge,
  final FigureTone badgeTone = FigureTone.neutral,
}) {}

abstract final class ReportFigureBuilder() {
  static const _noValue = '—';

  static ReportFigures revenue(FinanceRevenueExpenses data) {
    final top = data.months.fold<int>(
      0,
      (best, month) => month.revenue.minor > best ? month.revenue.minor : best,
    );
    final first = data.months.firstOrNull;
    final last = data.months.lastOrNull;
    return ReportFigures(
      title: 'Loyers et dépenses',
      subtitle: first == null || last == null
          ? 'Aucun mois sur la période'
          : first.month == last.month
          ? ReportFormat.monthYear(first.start)
          : '${ReportFormat.monthYear(first.start)} – '
                '${ReportFormat.monthYear(last.start).toLowerCase()}',
      unit: ReportFormat.unit(data.currency),
      kpis: [
        FigureKpi('Revenus', data.revenue.text, FigureTone.ok),
        FigureKpi('Dépenses', data.expenses.text, FigureTone.error),
        FigureKpi('Net avant financement', data.netBeforeFinancing.text),
        FigureKpi(
          'Taux de dépenses',
          data.revenue.minor <= 0
              ? _noValue
              : ReportFormat.percentBp(
                  ReportFormat.shareBp(data.expenses.minor, data.revenue.minor),
                ),
        ),
      ],
      bars: [
        for (final month in data.months)
          FigureBar(
            ReportFormat.monthLetters(month.start),
            top <= 0 ? 0 : month.revenue.minor / top,
          ),
      ],
      barsLabel: 'Revenus par mois',
      columns: const [
        FigureColumn('Mois', flex: 1.2, end: false),
        FigureColumn('Revenus'),
        FigureColumn('Dépenses'),
        FigureColumn('Net'),
      ],
      rows: [
        for (final month in data.months)
          FigureRow(
            [
              ReportFormat.monthYear(month.start),
              ReportFormat.plain(month.revenue),
              ReportFormat.plain(month.expenses),
              ReportFormat.plain(month.netBeforeFinancing),
            ],
            const [
              FigureTone.neutral,
              FigureTone.neutral,
              FigureTone.neutral,
              FigureTone.ok,
            ],
          ),
      ],
      footer: FigureRow([
        'Total',
        ReportFormat.plain(data.revenue),
        ReportFormat.plain(data.expenses),
        ReportFormat.plain(data.netBeforeFinancing),
      ]),
    );
  }

  static const _agingLabels = {
    AgingBucketKey.upTo30: '0 – 30 jours',
    AgingBucketKey.upTo60: '31 – 60 jours',
    AgingBucketKey.upTo90: '61 – 90 jours',
    AgingBucketKey.over90: 'Plus de 90 jours',
  };
  static const _agingShort = {
    AgingBucketKey.upTo30: '0–30 j',
    AgingBucketKey.upTo60: '31–60',
    AgingBucketKey.upTo90: '61–90',
    AgingBucketKey.over90: '+90 j',
  };
  static const _agingShades = {
    AgingBucketKey.upTo30: BarShade.accent,
    AgingBucketKey.upTo60: BarShade.light,
    AgingBucketKey.upTo90: BarShade.mid,
    AgingBucketKey.over90: BarShade.danger,
  };

  /// Les dossiers « à relancer » sont les impayés de plus de 30 jours.
  static int toChase(FinanceAging data) => data.buckets
      .where((bucket) => bucket.bucket != AgingBucketKey.upTo30)
      .fold(0, (sum, bucket) => sum + bucket.count);

  static Money overNinety(FinanceAging data) =>
      data.buckets
          .where((bucket) => bucket.bucket == AgingBucketKey.over90)
          .map((bucket) => bucket.amount)
          .firstOrNull ??
      Money(0, data.total.currency);

  static ReportFigures aging(FinanceAging data) {
    final top = data.buckets.fold<int>(
      0,
      (best, bucket) => bucket.amount.minor > best ? bucket.amount.minor : best,
    );
    final critical = overNinety(data);
    return ReportFigures(
      title: 'Impayés par ancienneté',
      subtitle: 'Instantané au ${Formatters.dateLong(data.asOf)}',
      unit: ReportFormat.unit(data.total.currency),
      badge: critical.minor > 0 ? 'Critique' : null,
      badgeTone: FigureTone.error,
      kpis: [
        FigureKpi('Total impayé', data.total.text, FigureTone.error),
        FigureKpi('Locataires', '${data.count}'),
        FigureKpi('Plus de 90 jours', critical.text, FigureTone.error),
        FigureKpi('Dossiers à relancer', '${toChase(data)}', FigureTone.warn),
      ],
      bars: [
        for (final bucket in data.buckets)
          FigureBar(
            _agingShort[bucket.bucket]!,
            top <= 0 ? 0 : bucket.amount.minor / top,
            _agingShades[bucket.bucket]!,
          ),
      ],
      barsLabel: 'Impayés par tranche d’ancienneté',
      columns: const [
        FigureColumn('Ancienneté', flex: 1.5, end: false),
        FigureColumn('Baux', flex: .7),
        FigureColumn('Montant', flex: 1.1),
        FigureColumn('Part', flex: .8),
      ],
      rows: [
        for (final bucket in data.buckets)
          FigureRow([
            _agingLabels[bucket.bucket]!,
            '${bucket.count}',
            ReportFormat.plain(bucket.amount),
            _share(bucket.amount.minor, data.total.minor),
          ]),
      ],
      footer: FigureRow([
        'Total',
        '${data.count}',
        ReportFormat.plain(data.total),
        _share(data.total.minor, data.total.minor),
      ]),
    );
  }

  static String _share(int part, int whole) => whole <= 0
      ? _noValue
      : ReportFormat.percentBp(ReportFormat.shareBp(part, whole));

  static int? averageRateBp(FinanceOccupancy data) {
    final rates = [for (final month in data.summary) ?month.rateBp];
    if (rates.isEmpty) return null;
    return rates.reduce((a, b) => a + b) ~/ rates.length;
  }

  static ReportFigures occupancy(FinanceOccupancy data) {
    final latest = data.summary.lastOrNull;
    final average = averageRateBp(data);
    String mean(int Function(OccupancySummary) read) => data.summary.isEmpty
        ? _noValue
        : ReportFormat.decimal(
            data.summary.map(read).reduce((a, b) => a + b) /
                data.summary.length,
          );
    final first = data.summary.firstOrNull;
    return ReportFigures(
      title: 'Occupation des lots',
      subtitle: first == null || latest == null || first.month == latest.month
          ? ReportFormat.monthYear(
              ReportFormat.monthOf(latest?.month ?? '1970-01'),
            )
          : '${ReportFormat.monthYear(ReportFormat.monthOf(first.month))} – '
                '${ReportFormat.monthYear(ReportFormat.monthOf(latest.month)).toLowerCase()}',
      unit: '${data.units.length} lots suivis',
      kpis: [
        FigureKpi(
          'Taux moyen',
          average == null ? _noValue : ReportFormat.percentBp(average),
          FigureTone.ok,
        ),
        FigureKpi('Occupés', latest == null ? _noValue : '${latest.occupied}'),
        FigureKpi(
          'En préavis',
          latest == null ? _noValue : '${latest.notice}',
          FigureTone.warn,
        ),
        FigureKpi(
          'Vacants',
          latest == null ? _noValue : '${latest.vacant}',
          FigureTone.error,
        ),
      ],
      bars: [
        for (final month in data.summary)
          FigureBar(
            ReportFormat.monthLetters(ReportFormat.monthOf(month.month)),
            (month.rateBp ?? 0) / 10000,
          ),
      ],
      barsLabel: 'Taux d’occupation par mois',
      columns: const [
        FigureColumn('Mois', flex: 1.2, end: false),
        FigureColumn('Occ.', flex: .8),
        FigureColumn('Préavis', flex: .8),
        FigureColumn('Vacants', flex: .8),
        FigureColumn('Taux', flex: .8),
      ],
      rows: [
        for (final month in data.summary)
          FigureRow([
            ReportFormat.monthYear(ReportFormat.monthOf(month.month)),
            '${month.occupied}',
            '${month.notice}',
            '${month.vacant}',
            month.rateBp == null
                ? _noValue
                : ReportFormat.percentBp(month.rateBp!),
          ]),
      ],
      footer: FigureRow([
        'Moyenne',
        mean((month) => month.occupied),
        mean((month) => month.notice),
        mean((month) => month.vacant),
        average == null ? _noValue : ReportFormat.percentBp(average),
      ]),
    );
  }

  static String _signed(ReportLine line) {
    final sign = line.direction == LineDirection.credit ? '+' : '−';
    return '$sign${ReportFormat.plain(line.amount)}';
  }

  static String _money(Money? value) => value?.text ?? _noValue;

  static ReportFigures managementReport(ReportDetail detail) {
    final report = detail.report;
    final totals = report.totals;
    final period = ReportPeriod(
      kind: report.periodKind,
      start: report.periodStart,
      end: report.periodEnd,
    );
    final label = report.periodKind == ReportPeriodKind.monthly
        ? period.label.toLowerCase()
        : period.label;
    return ReportFigures(
      title: report.mandantName ?? 'Mandant (brouillon)',
      subtitle: 'Compte rendu de gestion · $label',
      unit: ReportFormat.unit(report.currency),
      badge: report.status.label,
      badgeTone: switch (report.status) {
        ReportStatus.published => FigureTone.ok,
        ReportStatus.generated => FigureTone.info,
        _ => FigureTone.neutral,
      },
      kpis: [
        FigureKpi('Loyers encaissés', _money(totals.collected), FigureTone.ok),
        FigureKpi('Honoraires TTC', _money(totals.fees)),
        FigureKpi('Travaux', _money(totals.works)),
        FigureKpi('Reversement', _money(totals.payout), FigureTone.ok),
      ],
      bars: const [],
      barsLabel: '',
      columns: const [
        FigureColumn('Date', width: 52, end: false),
        FigureColumn('Libellé', end: false),
        FigureColumn('Montant', width: 78),
      ],
      rows: [
        for (final line in detail.lines)
          if (!line.kind.isInformative)
            FigureRow(
              [ReportFormat.dayMonth(line.date), line.label, _signed(line)],
              [
                FigureTone.neutral,
                FigureTone.neutral,
                line.direction == LineDirection.credit
                    ? FigureTone.ok
                    : FigureTone.neutral,
              ],
            ),
      ],
      footer: FigureRow([
        '',
        'Solde de clôture',
        totals.closingBalance == null
            ? _noValue
            : ReportFormat.plain(totals.closingBalance!),
      ]),
    );
  }
}
