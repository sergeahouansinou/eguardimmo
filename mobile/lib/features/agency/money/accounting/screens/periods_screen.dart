import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../models/accounting_period.dart';
import '../viewmodels/periods_viewmodel.dart';

class const PeriodsScreen({
  super.key,
  final DateTime Function() clock = DateTime.now,
}) extends StatefulWidget {
  @override
  State<PeriodsScreen> createState() => _PeriodsScreenState();
}

class _PeriodsScreenState() extends State<PeriodsScreen> {
  late int _year = widget.clock().year;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PeriodsViewModel>();
    final current = widget.clock().year;
    return SubPageScaffold(
      title: 'Périodes comptables',
      fallbackRoute: RouteName.agencyMoneyHome,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<AccountingPeriod>>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, periods) {
            final years = {
              current,
              _year,
              for (final period in periods) period.year,
            }.toList()..sort((a, b) => b.compareTo(a));
            final closed = {
              for (final period in periods)
                if (period.year == _year) period.month: period,
            };
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                const InlineMessage(
                  message:
                      'Une période clôturée n’accepte plus d’écriture. '
                      'Pour corriger un mois clôturé, passez une écriture '
                      'rectificative dans le mois ouvert.',
                  tone: PillTone.info,
                ),
                const SizedBox(height: AppSpacing.md),
                ChipRow(
                  children: [
                    for (final year in years)
                      AppChoiceChip(
                        label: '$year',
                        selected: year == _year,
                        onSelected: () => setState(() => _year = year),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                RuledGroup(
                  children: [
                    for (var month = 1; month <= 12; month++)
                      _MonthRow(
                        year: _year,
                        month: month,
                        period: closed[month],
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class const _MonthRow({
  required final int year,
  required final int month,
  required final AccountingPeriod? period,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final closedAt = period?.closedAt;
    return RegisterRow(
      title: Formatters.monthYear(DateTime(year, month)),
      subtitle: closedAt == null
          ? null
          : 'Clôturée le ${Formatters.dateLong(closedAt)}',
      status: StatusPill(
        label: closedAt == null ? 'Ouverte' : 'Clôturée',
        tone: closedAt == null ? PillTone.success : PillTone.neutral,
      ),
    );
  }
}
