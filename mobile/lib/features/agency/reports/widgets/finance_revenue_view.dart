import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/finance_models.dart';
import 'analytics_bars.dart';

class const FinanceRevenueView({
  super.key,
  required final FinanceRevenueExpenses data,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final net = data.netAfterFinancing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.section,
      children: [
        SectionCard(
          title: 'Résultat de la période',
          children: [
            KeyValueRow(label: 'Recettes', value: data.revenue.text),
            KeyValueRow(label: 'Dépenses', value: data.expenses.text),
            KeyValueRow(
              label: 'Résultat avant financement',
              value: data.netBeforeFinancing.text,
            ),
            KeyValueRow(
              label: 'Financement des prêts',
              value: data.financing.text,
            ),
            KeyValueRow(
              label: 'Résultat après financement',
              value: net.text,
              emphasized: true,
              tone: net.minor < 0 ? PillTone.danger : null,
            ),
          ],
        ),
        if (data.months.isNotEmpty)
          SectionCard(
            title: 'Mois par mois',
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: MonthBars(
                  firstLabel: 'Recettes',
                  secondLabel: 'Dépenses',
                  data: [
                    for (final month in data.months)
                      MonthBarData(
                        month: month.start,
                        first: month.revenue.minor,
                        second: month.expenses.minor,
                        semanticLabel:
                            '${month.month} : recettes ${month.revenue.text}, dépenses ${month.expenses.text}',
                      ),
                  ],
                ),
              ),
            ],
          ),
        _Units(units: data.units),
      ],
    );
  }
}

class const _Units({required final List<FinanceUnitFigures> units})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (units.isEmpty) {
      return const SectionCard(
        title: 'Par lot',
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text('Aucune écriture sur cette période.'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Par lot'),
        for (var i = 0; i < units.length; i++)
          RuledItem(
            position: RuledPosition.of(i, units.length),
            child: CompactRow(
              title: units[i].label,
              subtitle:
                  '${units[i].propertyName ?? 'Sans immeuble'} · dépenses ${units[i].expenses.text}',
              trailing: units[i].revenue.text,
            ),
          ),
      ],
    );
  }
}
