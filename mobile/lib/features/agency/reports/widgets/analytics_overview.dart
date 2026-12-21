import 'package:flutter/material.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/analytics_models.dart';
import '../models/analytics_period.dart';
import '../viewmodels/analytics_viewmodel.dart';
import 'analytics_bars.dart';
import 'analytics_filters.dart';
import 'analytics_gauge.dart';
import 'analytics_kpis.dart';
import 'analytics_mandants.dart';

class const AnalyticsOverview({
  super.key,
  required final AnalyticsViewModel viewModel,
  required final AgencyAnalytics analytics,
  required final ListDisplayController<AnalyticsMandant> display,
  required final ValueChanged<AnalyticsPeriod> onPeriod,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const gutter = EdgeInsets.symmetric(horizontal: AppSpacing.screenGutter);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.screenGutter),
      children: [
        Padding(
          padding: gutter.copyWith(top: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.section,
            children: [
              _Filters(
                viewModel: viewModel,
                analytics: analytics,
                onPeriod: onPeriod,
              ),
              if (viewModel.exportError case final message?)
                InlineMessage(message: message),
              if (!analytics.hasActivity &&
                  viewModel.mandantId == null &&
                  viewModel.propertyId == null)
                const InlineMessage(
                  message: 'Aucun lot sous mandat sur cette période : les chiffres apparaîtront dès qu’un mandat sera actif.',
                  tone: PillTone.info,
                ),
              AnalyticsKpiCards(analytics: analytics),
              SectionCard(
                title: 'Loyers encaissés et dépenses',
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: MonthBars(
                      firstLabel: 'Loyers encaissés',
                      secondLabel: 'Dépenses',
                      data: [
                        for (final month in analytics.months)
                          MonthBarData(
                            month: month.start,
                            first: month.rentCollected.minor,
                            second: month.expenses.minor,
                            semanticLabel:
                                '${month.month} : loyers ${month.rentCollected.text}, dépenses ${month.expenses.text}',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              SectionCard(
                title: 'Occupation du portefeuille',
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: OccupancyGauge(occupancy: analytics.occupancy),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        MandantFigures(controller: display, mandants: analytics.mandants),
      ],
    );
  }
}

class const _Filters({
  required final AnalyticsViewModel viewModel,
  required final AgencyAnalytics analytics,
  required final ValueChanged<AnalyticsPeriod> onPeriod,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      PeriodChips(selected: viewModel.period, onSelected: onPeriod),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          FacetFilter(
            title: 'Mandant',
            allLabel: 'tous',
            selectedId: viewModel.mandantId,
            choices: [
              for (final mandant in analytics.facets.mandants)
                FacetChoice(id: mandant.id, label: mandant.label),
            ],
            onSelected: viewModel.selectMandant,
          ),
          FacetFilter(
            title: 'Immeuble',
            allLabel: 'tous',
            selectedId: viewModel.propertyId,
            choices: [
              for (final property in analytics.facets.properties)
                FacetChoice(id: property.id, label: property.label),
            ],
            onSelected: viewModel.selectProperty,
          ),
        ],
      ),
    ],
  );
}
