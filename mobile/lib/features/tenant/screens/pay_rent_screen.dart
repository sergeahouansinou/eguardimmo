import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/active_polling.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/write_reporting.dart';
import '../models/online_payment.dart';
import '../viewmodels/pay_rent_viewmodel.dart';

class const PayRentScreen({super.key}) extends StatefulWidget {
  @override
  State<PayRentScreen> createState() => _PayRentScreenState();
}

class _PayRentScreenState()
    extends State<PayRentScreen>
    with WriteReporting<PayRentScreen> {
  Future<void> _pay(PayRentViewModel viewModel) async {
    final done = await report(viewModel.pay, 'Paiement préparé.');
    if (done) await _resume(viewModel);
  }

  Future<void> _resume(PayRentViewModel viewModel) async {
    if (viewModel.sheetRequest != null) return viewModel.openSheet();
    if (viewModel.checkoutUrl case final url?) await _open(url);
  }

  Future<void> _open(Uri url) async {
    final opened = await context.read<UrlOpener>().open(url);
    if (!opened && mounted) {
      setState(
        () => writeError = 'La page de paiement n’a pas pu s’ouvrir. Réessayez dans un instant.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PayRentViewModel>();
    final options = viewModel.state.dataOrNull;
    final blocked =
        options == null || (!options.available && viewModel.payment == null);
    return ActivePolling(
      onActiveChanged: viewModel.setActive,
      child: SubPageScaffold(
        title: 'Payer mon loyer',
        fallbackRoute: RouteName.tenantRent,
        footer: blocked
            ? null
            : switch (viewModel.step) {
                PayStep.select => _selectBar(viewModel),
                PayStep.confirm => _confirmBar(viewModel),
                PayStep.result => _resultBar(viewModel),
              },
        body: AsyncBody<PaymentOptions>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, options) => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              ...switch (viewModel.step) {
                _ when !options.available && viewModel.payment == null => [
                  InlineMessage(message: options.unavailableText),
                  ..._inProgress(viewModel),
                ],
                PayStep.select => [
                  ..._inProgress(viewModel),
                  ..._select(context, viewModel),
                ],
                PayStep.confirm => _confirm(viewModel),
                PayStep.result => _result(viewModel),
              },
              if (writeError case final error?) ...[
                const SizedBox(height: AppSpacing.md),
                InlineMessage(message: error),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountBar(String label, String amount, Widget action) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              Text(amount, style: theme.textTheme.titleMedium),
            ],
          ),
        ),
        action,
      ],
    );
  }

  Widget _selectBar(PayRentViewModel viewModel) => _amountBar(
    'Montant à payer',
    viewModel.selectedTotal?.text ?? '—',
    AppButton(label: 'Continuer', onPressed: viewModel.review),
  );

  Widget _confirmBar(PayRentViewModel viewModel) {
    final total = viewModel.selectedTotal;
    return ActionRow(
      children: [
        TextButton(
          onPressed: viewModel.busy ? null : viewModel.edit,
          child: const Text('Modifier'),
        ),
        AppButton(
          label: total == null ? 'Payer' : 'Payer ${total.text}',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _pay(viewModel),
        ),
      ],
    );
  }

  Widget _resultBar(PayRentViewModel viewModel) {
    final status = viewModel.payment!.status;
    final locked = viewModel.busy || viewModel.presenting;
    if (status == OnlinePaymentStatus.succeeded) {
      return AppButton(
        label: 'Voir mes loyers',
        expanded: true,
        onPressed: () =>
            RouterManager.go(Navigator.of(context), RouteName.tenantRent),
      );
    }
    if (!status.isLive) {
      return AppButton(
        label: 'Nouveau paiement',
        expanded: true,
        onPressed: viewModel.restart,
      );
    }
    return ActionRow(
      children: [
        if (status == OnlinePaymentStatus.pending && !viewModel.submitted)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: context.palette.onDangerSoft,
            ),
            onPressed: locked
                ? null
                : () => report(viewModel.cancel, 'Paiement annulé.'),
            child: const Text('Annuler'),
          )
        else
          const SizedBox.shrink(),
        if (viewModel.canResume)
          AppButton(
            label: 'Reprendre',
            loading: viewModel.presenting,
            onPressed: locked ? null : () => _resume(viewModel),
          ),
      ],
    );
  }

  List<Widget> _inProgress(PayRentViewModel viewModel) => [
    if (viewModel.inProgress.isNotEmpty) ...[
      const SizedBox(height: AppSpacing.md),
      const SectionLabel(title: 'Paiement en cours'),
      RuledGroup(
        children: [
          for (final payment in viewModel.inProgress)
            RegisterRow(
              icon: Icons.hourglass_top_rounded,
              iconTone: PillTone.info,
              title: payment.method.label,
              amount: payment.amount.text,
              subtitle:
                  'Commencé le ${Formatters.dateTime(payment.createdAt.toLocal())}',
              status: Text(payment.status.label),
              note: 'Reprendre',
              semanticLabel:
                  'Reprendre le paiement de ${payment.amount.text}, ${payment.status.label}',
              onTap: () => viewModel.resume(payment),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.section),
    ],
  ];

  List<Widget> _select(BuildContext context, PayRentViewModel viewModel) {
    final options = viewModel.state.dataOrNull!;
    return [
      SectionCard(
        title: 'Échéances à régler',
        children: [
          for (final installment in viewModel.payable)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: viewModel.selected.contains(installment.id),
              onChanged: (_) => viewModel.toggle(installment.id),
              title: Text(
                'Échéance du ${Formatters.dateLong(installment.dueDate)}',
              ),
              subtitle: Text('Reste dû : ${installment.remaining.text}'),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.section),
      SectionLabel(title: 'Moyen de paiement'),
      ChipRow(
        children: [
          for (final method in options.methods)
            AppChoiceChip(
              label: method.label,
              selected: viewModel.method == method,
              onSelected: () => viewModel.choose(method),
            ),
        ],
      ),
      if (viewModel.selectionError case final error?) ...[
        const SizedBox(height: AppSpacing.md),
        InlineMessage(message: error),
      ],
    ];
  }

  List<Widget> _confirm(PayRentViewModel viewModel) {
    final total = viewModel.selectedTotal;
    return [
      SectionCard(
        title: 'Confirmer le paiement',
        children: [
          KeyValueRow(
            label: 'Échéances',
            value: '${viewModel.selected.length}',
          ),
          KeyValueRow(label: 'Moyen', value: viewModel.method!.label),
          KeyValueRow(
            label: 'Total à payer',
            value: total?.text ?? '—',
            emphasized: true,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Vos coordonnées bancaires sont saisies chez le prestataire de paiement : eGuardImmo ne les voit jamais.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }

  List<Widget> _result(PayRentViewModel viewModel) {
    final payment = viewModel.payment!;
    final status = payment.status;
    final tone = switch (status) {
      OnlinePaymentStatus.succeeded => PillTone.success,
      OnlinePaymentStatus.pending ||
      OnlinePaymentStatus.processing => PillTone.info,
      _ => PillTone.danger,
    };
    return [
      StatusPill(label: status.label, tone: tone),
      if (status.isLive)
        Text(
          'Le résultat s’affichera ici dès que le prestataire l’aura confirmé.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      const SizedBox(height: AppSpacing.md),
      SectionCard(
        title: 'Votre paiement',
        trailing: status.isLive
            ? TextButton(
                onPressed: viewModel.refreshStatus,
                child: const Text('Actualiser'),
              )
            : null,
        children: [
          KeyValueRow(label: 'Montant', value: payment.amount.text),
          KeyValueRow(label: 'Moyen', value: payment.method.label),
          KeyValueRow(
            label: 'Échéances',
            value: '${payment.installmentIds.length}',
          ),
          if (payment.confirmedAt case final at?)
            KeyValueRow(label: 'Confirmé le', value: Formatters.dateLong(at)),
        ],
      ),
      if (viewModel.checkoutError case final error? when status.isLive) ...[
        const SizedBox(height: AppSpacing.md),
        InlineMessage(message: error),
      ],
      if (viewModel.sheetError case final error?) ...[
        const SizedBox(height: AppSpacing.md),
        InlineMessage(message: error),
      ],
      if (viewModel.statusError case final error?) ...[
        const SizedBox(height: AppSpacing.md),
        InlineMessage(message: error),
      ],
    ];
  }
}
