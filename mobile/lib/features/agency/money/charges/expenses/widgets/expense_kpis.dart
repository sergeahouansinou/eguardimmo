import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/stat_tile.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../models/expense_overview.dart';

class const ExpenseKpisView(final ExpenseKpis kpis, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      StatTilePair(
        left: StatTile(
          label: 'Dépensé ce mois',
          value: kpis.spent.text,
          detail: _count(kpis.spentCount),
        ),
        right: StatTile(
          label: 'Récupérable',
          value: kpis.recoverable.text,
          detail: 'sur les locataires',
        ),
      ),
      StatTilePair(
        left: StatTile(
          label: 'À valider',
          value: kpis.toApprove.amount.text,
          detail: _count(kpis.toApprove.count),
          detailTone: kpis.toApprove.count > 0
              ? PillTone.warning
              : PillTone.neutral,
        ),
        right: StatTile(
          label: 'À payer',
          value: kpis.toPay.amount.text,
          detail: _count(kpis.toPay.count),
        ),
      ),
    ],
  );

  static String _count(int count) => '$count dépense${count > 1 ? 's' : ''}';
}
