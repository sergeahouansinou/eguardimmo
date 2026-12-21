import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/lease_rent.dart';
import '../models/payment_commands.dart';
import '../models/rent_access.dart';
import '../rent_route_names.dart';
import '../viewmodels/lease_rent_viewmodel.dart';
import '../widgets/refund_sheet.dart';
import '../widgets/rent_text.dart';

class const LeaseRentScreen({super.key}) extends StatefulWidget {
  @override
  State<LeaseRentScreen> createState() => _LeaseRentScreenState();
}

class _LeaseRentScreenState()
    extends State<LeaseRentScreen>
    with WriteReporting<LeaseRentScreen> {
  String? _notice;

  Future<void> _generate(LeaseRentViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Générer les échéances du bail ?',
      message: 'Les échéances manquantes dont l’avis est dû sont créées. Une période déjà générée, même annulée, n’est jamais régénérée.',
      confirmLabel: 'Générer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => _notice = null);
    final done = await report(viewModel.generate, 'Génération terminée.');
    if (done && mounted) {
      setState(() => _notice = viewModel.generation?.summary);
    }
  }

  Future<void> _refund(LeaseRentViewModel viewModel, LeaseRent data) async {
    final command = await askRefund(
      context,
      leaseId: data.lease.id,
      advance: data.balance.advance,
    );
    if (command == null || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Rembourser cette avance ?',
      message:
          'Un remboursement de ${Formatters.money(command.amountMinor, currency: data.balance.advance.currency)} sera enregistré au grand livre pour ${data.lease.tenantLabel}. Il ne peut pas être annulé ici.',
      confirmLabel: 'Confirmer le remboursement',
      keepLabel: 'Revenir',
    );
    if (confirmed && mounted) {
      await report(
        () => viewModel.refundAdvance(command),
        'Remboursement enregistré.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseRentViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Loyers du bail',
      fallbackRoute: MoneyRoutes.rentOverview,
      footer: data != null && access.canRecord
          ? AppButton(
              label: 'Enregistrer un paiement',
              expanded: true,
              onPressed: () async {
                await Navigator.pushNamed<Object?>(
                  context,
                  RentRoutes.newPayment,
                  arguments: PaymentTarget(
                    leaseId: data.lease.id,
                    suggested: data.balance.balance,
                  ),
                );
                if (mounted) await viewModel.load();
              },
            )
          : null,
      body: AsyncBody<LeaseRent>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_notice case final message?) ...[
                InlineMessage(message: message, tone: PillTone.success),
                const SizedBox(height: AppSpacing.md),
              ],
              _Header(data: data),
              const SizedBox(height: AppSpacing.xl),
              _Balance(data: data),
              const SizedBox(height: AppSpacing.section),
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  if (access.canOperate)
                    TextButton(
                      onPressed: viewModel.busy
                          ? null
                          : () => _generate(viewModel),
                      child: const Text('Générer les échéances'),
                    ),
                  if (access.canRefund && !data.balance.advance.isZero)
                    TextButton(
                      onPressed: viewModel.busy
                          ? null
                          : () => _refund(viewModel, data),
                      child: const Text('Rembourser l’avance'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.section),
              _Installments(data: data),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Header({required final LeaseRent data}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xs,
    children: [
      Text(
        data.lease.tenantLabel,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(
        RentText.joined([data.lease.reference, data.lease.unitLabel]),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );
}

class const _Balance({required final LeaseRent data}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final balance = data.balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Solde du bail'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Reste dû',
              value: balance.balance.text,
              emphasized: true,
              tone: balance.balance.isZero ? PillTone.success : PillTone.danger,
            ),
            KeyValueRow(label: 'Dont en retard', value: balance.overdue.text),
            KeyValueRow(label: 'Avance', value: balance.advance.text),
            KeyValueRow(
              label: 'Échéances impayées',
              value: '${balance.unpaidCount}',
            ),
            if (balance.oldestUnpaidDueDate case final day?)
              KeyValueRow(
                label: 'Plus ancienne impayée',
                value: Formatters.dateLong(day),
              ),
          ],
        ),
      ],
    );
  }
}

class const _Installments({required final LeaseRent data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionLabel(title: 'Dernières échéances'),
      if (data.installments.isEmpty)
        Text(
          'Aucune échéance générée pour ce bail.',
          style: Theme.of(context).textTheme.bodyMedium,
        )
      else
        RuledGroup(
          children: [
            for (final item in data.installments)
              RegisterRow(
                title: RentText.period(item.periodStart, item.periodEnd),
                amount: item.total.text,
                status: RentText.status(item.status, overdue: item.isOverdue),
                note: item.outstanding == null || item.outstanding!.isZero
                    ? null
                    : 'Reste ${item.outstanding!.text}',
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  RentRoutes.installment,
                  arguments: ResourceArgs(item.id),
                ),
              ),
          ],
        ),
      if (data.truncated)
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.sm),
          child: InlineMessage(
            message: 'Liste partielle : seules les échéances lues sont triées.',
          ),
        ),
    ],
  );
}
