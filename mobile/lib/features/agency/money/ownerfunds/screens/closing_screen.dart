import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/support.dart';
import '../viewmodels/trust_viewmodel.dart';
import '../widgets/owner_funds_parts.dart';
import '../widgets/payout_filter_chips.dart';

class const ClosingScreen({super.key}) extends StatefulWidget {
  @override
  State<ClosingScreen> createState() => _ClosingScreenState();
}

class _ClosingScreenState()
    extends State<ClosingScreen>
    with OwnerFundsWrites<ClosingScreen> {
  Future<void> _close(ClosingViewModel model) async {
    final confirmed = await confirmAction(
      context,
      title: 'Clôturer ${monthLabel(model.month)} ?',
      message:
          'La période est verrouillée : plus aucune écriture ne peut y être '
          'passée ni corrigée. Cette action est auditée et irréversible.',
      confirmLabel: 'Clôturer le mois',
      keepLabel: 'Revenir',
    );
    if (!confirmed || !mounted) return;
    await report(
      () => model.close(reauthRunnerOf(context)),
      '${monthLabel(model.month)} clôturé.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ClosingViewModel>();
    final access = ownerFundsAccessOf(context);
    final checklist = model.state.dataOrNull?.checklist;
    final canClose =
        checklist != null && checklist.canClose && access.canSensitive;
    return SubPageScaffold(
      title: 'Clôture mensuelle',
      fallbackRoute: MoneyRoutes.trust,
      footer: canClose
          ? AppButton(
              label: 'Clôturer ${monthLabel(model.month)}',
              expanded: true,
              loading: model.busy,
              onPressed: () => _close(model),
            )
          : null,
      body: AsyncBody<ClosingData>(
        state: model.state,
        onRetry: model.load,
        builder: (context, data) => RefreshIndicator(
          onRefresh: model.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              ?writeErrorBanner,
              MonthChips(
                months: model.months,
                selected: model.month,
                onChanged: (month) {
                  if (month != null) model.selectMonth(month);
                },
              ),
              InfoCard(
                child: Column(
                  children: [
                    KeyValueRow(
                      label: 'État',
                      value: data.checklist.closed
                          ? 'Clos'
                          : data.checklist.ended
                          ? 'À clôturer'
                          : 'Mois en cours',
                      tone: data.checklist.closed
                          ? PillTone.success
                          : PillTone.info,
                    ),
                    KeyValueRow(
                      label: 'Étapes terminées',
                      value:
                          '${data.checklist.doneCount} sur ${data.checklist.steps.length}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final warning in model.warnings) ...[
                InlineMessage(message: warning, tone: PillTone.warning),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (data.checklist.blockers.isNotEmpty) ...[
                const SectionLabel(title: 'À régler avant la clôture'),
                for (final blocker in data.checklist.blockers) ...[
                  InlineMessage(message: blocker.label, tone: PillTone.danger),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
              const SectionLabel(title: 'Étapes'),
              InfoCard(
                child: Column(
                  children: [
                    for (final step in data.checklist.steps)
                      KeyValueRow(
                        label: step.key.label,
                        value: step.done ? 'Fait' : 'À faire',
                        tone: step.done ? PillTone.success : PillTone.warning,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel(title: 'Périodes closes'),
              if (data.periods.isEmpty)
                const InfoCard(child: Text('Aucune période clôturée.'))
              else
                InfoCard(
                  child: Column(
                    children: [
                      for (final period in data.periods)
                        KeyValueRow(
                          label: monthLabel(period.month),
                          value: 'Clos le ${dayText(period.closedAt)}',
                        ),
                    ],
                  ),
                ),
              if (!access.canSensitive) ...[
                const SizedBox(height: AppSpacing.lg),
                const ReadOnlyNotice(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
