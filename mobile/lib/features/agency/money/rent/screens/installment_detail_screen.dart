import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/installment_detail.dart';
import '../models/payment_commands.dart';
import '../models/rent_access.dart';
import '../rent_route_names.dart';
import '../viewmodels/installment_detail_viewmodel.dart';
import '../widgets/installment_sections.dart';
import '../widgets/reason_sheet.dart';
import '../widgets/rent_documents.dart';
import '../widgets/rent_text.dart';

class const InstallmentDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentDetailScreen> createState() =>
      _InstallmentDetailScreenState();
}

class _InstallmentDetailScreenState()
    extends State<InstallmentDetailScreen>
    with WriteReporting<InstallmentDetailScreen> {
  Future<void> _issueNotice(InstallmentDetailViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre l’avis d’échéance ?',
      message: 'L’avis est numéroté et figé, et le loyer est appelé au grand livre. Le locataire est notifié à l’émission.',
      confirmLabel: 'Émettre l’avis',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) {
      await report(viewModel.issueNotice, 'Avis d’échéance émis.');
    }
  }

  Future<void> _issueReceipt(InstallmentDetailViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre la quittance ?',
      message: 'La quittance de loyer est numérotée et figée. Le locataire est notifié à l’émission.',
      confirmLabel: 'Émettre la quittance',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) {
      await report(viewModel.issueReceipt, 'Quittance émise.');
    }
  }

  Future<void> _cancel(InstallmentDetailViewModel viewModel) async {
    final reason = await askReason(
      context,
      title: 'Annuler l’échéance ?',
      message: 'L’appel de loyer est contrepassé au grand livre. La période reste prise : elle ne sera jamais régénérée. Une échéance encaissée ne s’annule qu’après l’annulation de ses paiements.',
      placeholder: 'Ex. Bail résilié avant cette période',
      submitLabel: 'Annuler l’échéance',
    );
    if (reason != null && mounted) {
      await report(() => viewModel.cancel(reason), 'Échéance annulée.');
    }
  }

  void _recordPayment(InstallmentDetail detail) {
    final outstanding = detail.installment.outstanding;
    Navigator.pushNamed<Object?>(
      context,
      RentRoutes.newPayment,
      arguments: PaymentTarget(
        leaseId: detail.installment.leaseId,
        context: RentText.period(
          detail.installment.periodStart,
          detail.installment.periodEnd,
        ),
        suggested: outstanding,
      ),
    ).then((_) {
      if (mounted) context.read<InstallmentDetailViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentDetailViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final detail = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Échéance',
      fallbackRoute: MoneyRoutes.installments,
      footer: detail == null ? null : _footer(viewModel, detail, access),
      body: AsyncBody<InstallmentDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Content(
            detail: detail,
            writeError: writeError,
            access: access,
            organization: viewModel.organization,
            onCancel: () => _cancel(viewModel),
          ),
        ),
      ),
    );
  }

  Widget? _footer(
    InstallmentDetailViewModel viewModel,
    InstallmentDetail detail,
    RentAccess access,
  ) {
    final item = detail.installment;
    if (item.canIssueNotice && access.canOperate) {
      return AppButton(
        label: 'Émettre l’avis d’échéance',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () => _issueNotice(viewModel),
      );
    }
    if (item.canRecordPayment && access.canRecord) {
      return AppButton(
        label: 'Enregistrer un paiement',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () => _recordPayment(detail),
      );
    }
    if (item.receiptState.canIssue && access.canOperate) {
      return AppButton(
        label: 'Émettre la quittance',
        expanded: true,
        loading: viewModel.busy,
        onPressed: () => _issueReceipt(viewModel),
      );
    }
    return null;
  }
}

class const _Content({
  required final InstallmentDetail detail,
  required final String? writeError,
  required final RentAccess access,
  required final String organization,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = detail.installment;
    final theme = Theme.of(context);
    final now = DateTime.now();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (writeError case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          detail.lease?.tenantLabel ?? 'Locataire',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        RentText.status(item.status, overdue: item.isOverdue),
        const SizedBox(height: AppSpacing.xl),
        InstallmentAmounts(installment: item),
        const SizedBox(height: AppSpacing.section),
        InstallmentFacts(detail: detail),
        const SizedBox(height: AppSpacing.section),
        InstallmentLines(installment: item),
        if (item.lines.isNotEmpty) const SizedBox(height: AppSpacing.section),
        InstallmentPayments(
          detail: detail,
          onOpen: (payment) => Navigator.pushNamed<Object?>(
            context,
            RentRoutes.payment,
            arguments: ResourceArgs(payment.id),
          ),
        ),
        if (detail.paymentsTruncated) ...[
          const SizedBox(height: AppSpacing.sm),
          const InlineMessage(
            message: 'Historique partiel : seuls les 1 000 derniers paiements du bail ont été lus.',
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        InstallmentTimeline(
          detail: detail,
          today: DateTime(now.year, now.month, now.day),
        ),
        const SizedBox(height: AppSpacing.section),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            if (item.notice case final notice?)
              TextButton(
                onPressed: () => openNotice(
                  context,
                  organization: organization,
                  installmentId: item.id,
                  number: notice.number,
                ),
                child: const Text('Aperçu de l’avis'),
              ),
            if (item.receipt case final receipt?)
              TextButton(
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RentRoutes.receipt,
                  arguments: ResourceArgs(receipt.id),
                ),
                child: const Text('Voir la quittance'),
              ),
            TextButton(
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RentRoutes.lease,
                arguments: ResourceArgs(item.leaseId),
              ),
              child: const Text('Solde du bail'),
            ),
            if (item.canCancel && access.canOperate)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: context.palette.onDangerSoft,
                ),
                onPressed: onCancel,
                child: const Text('Annuler l’échéance'),
              ),
          ],
        ),
      ],
    );
  }
}
