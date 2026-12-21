import 'package:flutter/material.dart';

import '../../../../core/display/display_bar.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/analytics_models.dart';
import 'analytics_format.dart';

class const MandantFigures({
  super.key,
  required final ListDisplayController<AnalyticsMandant> controller,
  required final List<AnalyticsMandant> mandants,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final shown = controller.apply(mandants);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenGutter),
            child: SectionLabel(title: 'Par mandant'),
          ),
          if (mandants.isNotEmpty)
            DisplayBar<AnalyticsMandant>(
              controller: controller,
              shown: shown.length,
              total: mandants.length,
            ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mandants.isEmpty)
                  const _Empty(
                    'Aucun mandant n’a de lot sous mandat sur cette période.',
                  )
                else if (shown.isEmpty)
                  const _Empty('Aucun mandant ne correspond à cette recherche.')
                else
                  for (var i = 0; i < shown.length; i++)
                    RuledItem(
                      position: RuledPosition.of(i, shown.length),
                      child: controller.options.mode == DisplayMode.compact
                          ? CompactRow(
                              title: shown[i].label,
                              subtitle:
                                  '${AnalyticsFormat.lots(shown[i].unitCount)} · revenus ${shown[i].revenue.text}',
                              trailing: shown[i].net.text,
                            )
                          : _MandantCard(mandant: shown[i]),
                    ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class const _Empty(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.palette.textMuted),
    ),
  );
}

class const _MandantCard({required final AnalyticsMandant mandant})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Text(
            mandant.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          Text(AnalyticsFormat.lots(mandant.unitCount), style: muted),
          _Line('Revenus', mandant.revenue.text),
          _Line('Dépenses', mandant.expenses.text),
          _Line('Net', mandant.net.text, strong: true),
        ],
      ),
    );
  }
}

class const _Line(
  final String label,
  final String value, {
  final bool strong = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: strong
              ? theme.textTheme.labelLarge
              : theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
