import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/unit.dart';
import '../viewmodels/unit_viewmodel.dart';
import 'unit_labels.dart';

class const UnitAnnexesTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final annexes = context.watch<AnnexesViewModel>();
    return RefreshIndicator(
      onRefresh: annexes.load,
      child: AsyncBody<UnitNode>(
        state: annexes.state,
        onRetry: annexes.load,
        isEmpty: (node) => node.annexes.isEmpty,
        emptyMessage: 'Ce lot n’a pas d’annexe : parking, cave, garage…',
        builder: (context, node) {
          final rows = node.flattenedAnnexes();
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              for (final (index, (unit, depth)) in rows.indexed)
                Padding(
                  padding: EdgeInsets.only(left: (depth - 1) * AppSpacing.xl),
                  child: RuledItem(
                    position: RuledPosition.of(index, rows.length),
                    child: InfoCard(
                      onTap: () => Navigator.pushNamed<Object?>(
                        context,
                        RouteName.agencyUnit,
                        arguments: ResourceArgs(unit.id),
                      ),
                      semanticLabel: 'Ouvrir l’annexe ${unit.reference}',
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unit.reference,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                Text(
                                  unit.isArchived
                                      ? '${unitSubtitle(unit)} · Archivé'
                                      : unitSubtitle(unit),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: context.palette.textMuted,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: AppSpacing.icon,
                            color: context.palette.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
