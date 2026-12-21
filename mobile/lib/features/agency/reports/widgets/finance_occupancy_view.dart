import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/section_card.dart';
import '../models/finance_models.dart';
import 'analytics_format.dart';

class const FinanceOccupancyView({
  super.key,
  required final FinanceOccupancy data,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (data.units.isEmpty) {
      return const SectionCard(
        title: 'Occupation',
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text('Aucun lot actif sur cette période.'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.section,
      children: [
        _Summary(summary: data.summary),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel(title: 'Par lot'),
            for (var i = 0; i < data.units.length; i++)
              RuledItem(
                position: RuledPosition.of(i, data.units.length),
                child: _UnitRow(unit: data.units[i]),
              ),
            const SizedBox(height: AppSpacing.md),
            const _Legend(),
          ],
        ),
      ],
    );
  }
}

Color _colorOf(OccupancyState state, AppPalette p) => switch (state) {
  OccupancyState.occupied => p.onSuccessSoft,
  OccupancyState.notice => p.onWarningSoft,
  OccupancyState.vacant => p.onDangerSoft,
};

class const _Summary({required final List<OccupancySummary> summary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Taux d’occupation par mois',
      children: [
        for (final entry in summary)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: MergeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AnalyticsFormat.monthShort(
                            DateTime.parse('${entry.month}-01'),
                          ),
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          '${entry.occupied} occupés · ${entry.notice} en préavis · ${entry.vacant} vacants',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    entry.rateBp == null
                        ? '—'
                        : AnalyticsFormat.percent(entry.rateBp!),
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class const _UnitRow({required final OccupancyUnit unit})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            unit.propertyName == null
                ? unit.label
                : '${unit.label} · ${unit.propertyName}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final cell in unit.months)
                Semantics(
                  label:
                      '${AnalyticsFormat.monthShort(DateTime.parse('${cell.month}-01'))} : ${cell.state.label}',
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _colorOf(cell.state, p),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const SizedBox.square(dimension: 14),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Legend() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          'Un carré par mois, du plus ancien au plus récent.',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: p.textMuted),
        ),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: [
            for (final state in OccupancyState.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _colorOf(state, p),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const SizedBox.square(dimension: 10),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    state.label,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: p.textMuted),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
