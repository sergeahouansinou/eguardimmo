import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/installment_detail.dart';
import '../models/rent_access.dart';
import '../models/rent_enums.dart';
import '../viewmodels/installment_detail_viewmodel.dart';
import '../widgets/linked_payments.dart';
import '../widgets/payment_messages.dart';
import '../widgets/pdf_block.dart';
import '../widgets/record_payment_sheet.dart';
import '../widgets/reg/dock_bar.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/rent_navigation.dart';
import '../widgets/rent_text.dart';

class const InstallmentDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentDetailScreen> createState() =>
      _InstallmentDetailScreenState();
}

class _InstallmentDetailScreenState() extends State<InstallmentDetailScreen> {
  String? _error;

  Future<void> _run(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    setState(() => _error = null);
    final result = await action();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showRentToast(context, success);
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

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
      await _run(viewModel.issueNotice, 'Avis d’échéance émis');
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
      await _run(viewModel.issueReceipt, 'Quittance émise');
    }
  }

  Future<void> _cancelInstallment(
    InstallmentDetailViewModel viewModel,
    InstallmentDetail detail,
  ) async {
    if (detail.payments.any((payment) => !payment.isCancelled)) {
      showRentToast(context, 'Annulez d’abord les paiements liés');
      return;
    }
    final reason = await askCancellationReason(
      context,
      title: 'Annuler l’échéance',
      message: 'L’appel de loyer est contrepassé ; la période reste prise.',
      label: 'Motif',
      placeholder: 'Raison de l’annulation…',
    );
    if (reason == null || !mounted) return;
    await _run(() => viewModel.cancel(reason), 'Échéance annulée');
  }

  Future<void> _cancelPayment(
    InstallmentDetailViewModel viewModel,
    InstallmentDetail detail,
    String paymentId,
  ) async {
    final receipt = detail.installment.receipt;
    final paid = detail.installment.status == InstallmentStatus.paid;
    final reason = await askCancellationReason(
      context,
      title: 'Annuler le paiement',
      message:
          'L’écriture est contrepassée, rien n’est supprimé.${paid && receipt != null ? ' La quittance ${receipt.number} sera déclarée nulle.' : ''}',
      label: 'Motif',
      placeholder: 'Raison de l’annulation…',
    );
    if (reason == null || !mounted) return;
    await _run(
      () => viewModel.cancelPayment(paymentId, reason),
      paid && receipt != null
          ? 'Paiement annulé · quittance ${receipt.number} déclarée nulle'
          : 'Paiement annulé',
    );
  }

  Future<void> _record(
    InstallmentDetailViewModel viewModel,
    InstallmentDetail detail,
  ) async {
    final item = detail.installment;
    final due = item.outstanding;
    if (due == null) return;
    final done = await showRecordPaymentSheet(
      context,
      leaseId: item.leaseId,
      due: due,
      leaseBalance: detail.balance.balance,
      onSubmit: viewModel.recordPayment,
    );
    if (done == true && mounted) {
      final recorded = viewModel.recorded;
      showRentToast(
        context,
        recorded == null
            ? 'Paiement enregistré'
            : paymentConfirmation(recorded),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentDetailViewModel>();
    final access = RentAccess(
      context.watch<MoneyAccessViewModel>().state.dataOrNull,
    );
    final detail = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Quittance',
      fallbackRoute: MoneyRoutes.installments,
      footer: detail == null ? null : _dock(viewModel, detail, access),
      body: AsyncBody<InstallmentDetail>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: _Content(
            viewModel: viewModel,
            detail: detail,
            access: access,
            error: _error,
            onCancelPayment: (id) => _cancelPayment(viewModel, detail, id),
          ),
        ),
      ),
    );
  }

  Widget? _dock(
    InstallmentDetailViewModel viewModel,
    InstallmentDetail detail,
    RentAccess access,
  ) {
    final item = detail.installment;
    final organization = viewModel.organization;
    final document = RentNavigation.document(context, organization, item);
    final cancelled = item.status == InstallmentStatus.cancelled;
    final hasPayments = detail.payments.any((p) => !p.isCancelled);
    final danger = access.canOperate && item.canCancel && !cancelled
        ? DockAction(
            label: 'Annuler l’échéance',
            icon: RentIcons.cancel,
            muted: hasPayments,
            onPressed: () => _cancelInstallment(viewModel, detail),
          )
        : null;
    DockAction? primary;
    final secondary = <DockAction>[];
    if (item.status == InstallmentStatus.paid) {
      if (item.receipt == null &&
          item.receiptState.canIssue &&
          access.canOperate) {
        primary = DockAction(
          label: 'Émettre la quittance',
          icon: RentIcons.issue,
          loading: viewModel.busy,
          onPressed: () => _issueReceipt(viewModel),
        );
      } else if (document != null) {
        primary = DockAction(
          label: 'Télécharger le PDF',
          icon: RentIcons.download,
          onPressed: document,
        );
      }
    } else if (item.canRecordPayment && access.canRecord) {
      primary = DockAction(
        label: 'Enregistrer un paiement',
        icon: RentIcons.addPayment,
        loading: viewModel.busy,
        onPressed: () => _record(viewModel, detail),
      );
      if (document != null) {
        secondary.add(
          DockAction(
            label: 'Télécharger l’avis d’échéance',
            icon: RentIcons.download,
            onPressed: document,
          ),
        );
      }
    } else if (item.canIssueNotice && access.canOperate) {
      primary = DockAction(
        label: 'Émettre l’avis d’échéance',
        icon: RentIcons.issue,
        loading: viewModel.busy,
        onPressed: () => _issueNotice(viewModel),
      );
    } else if (document != null) {
      primary = DockAction(
        label: 'Télécharger le PDF',
        icon: RentIcons.download,
        onPressed: document,
      );
    }
    if (primary == null) return null;
    return DockBar(primary: primary, secondary: secondary, danger: danger);
  }
}

class const _Content({
  required final InstallmentDetailViewModel viewModel,
  required final InstallmentDetail detail,
  required final RentAccess access,
  required final String? error,
  required final ValueChanged<String> onCancelPayment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = detail.installment;
    final organization = viewModel.organization;
    final read = viewModel.reader;
    final paid = item.status == InstallmentStatus.paid;
    final doc = paid && item.receipt != null ? item.receipt : item.notice;
    final payments = detail.payments;
    final hasPayments = payments.any((p) => !p.isCancelled);
    final (label, tone) = switch (item.status) {
      InstallmentStatus.cancelled => ('Annulée', RegTone.neutral),
      InstallmentStatus.paid => ('Quittance', RegTone.success),
      InstallmentStatus.partiallyPaid => ('Reçu (partiel)', RegTone.info),
      InstallmentStatus.issued => ('Impayée', RegTone.warning),
      InstallmentStatus.upcoming => ('À venir', RegTone.info),
    };
    final path = paid && item.receipt != null
        ? read.receiptPath(organization, item.receipt!.id)
        : read.noticePath(organization, item.id);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
      children: [
        Center(
          child: BadgeText(label: label, tone: tone),
        ),
        if (error case final message?) ...[
          const SizedBox(height: 8),
          InlineMessage(message: message),
        ],
        if (item.isOverdue) ...[
          const SizedBox(height: 8),
          const Center(
            child: BadgeText(label: 'En retard', tone: RegTone.danger),
          ),
        ],
        if (doc != null) ...[
          const SizedBox(height: 10),
          PdfBlock(
            key: ValueKey(doc.id),
            fileName: '${doc.number}.pdf',
            load: () => read.file(path),
            onExpand: () => showDocumentViewer(
              context,
              title: '${paid ? 'Quittance' : 'Avis'} ${doc.number}',
              fileName: '${doc.number}.pdf',
              load: () => read.file(path),
            ),
          ),
        ],
        const RegSection(title: 'Informations'),
        const SizedBox(height: 6),
        RegList(
          children: [
            RegCard(
              children: [
                Kvr(label: 'Bail', value: item.leaseReference ?? '—'),
                Kvr(
                  label: 'Période',
                  value: RentText.period(item.periodStart, item.periodEnd),
                ),
                Kvr(
                  label: 'Échéance',
                  value: Formatters.dateLong(item.dueDate),
                ),
                if (item.notice case final notice?)
                  Kvr(
                    label: 'Avis émis le',
                    value:
                        '${Formatters.dateLong(notice.issuedOn)} · ${notice.number}',
                  ),
                if (item.status == InstallmentStatus.cancelled)
                  Kvr(
                    label: 'Annulée le',
                    value: RentText.joined([
                      item.cancelledOn == null
                          ? null
                          : Formatters.dateLong(item.cancelledOn!),
                      item.cancellationReason,
                    ]),
                  ),
                Kvr(
                  label: 'Total payé',
                  value:
                      (item.paidAmount ?? Money(0, item.total.currency)).text,
                  tone: RegTone.success,
                ),
                Kvr(
                  label: 'Reste dû',
                  value: (item.outstanding ?? item.total).text,
                  tone: (item.outstanding?.minor ?? 1) > 0
                      ? RegTone.danger
                      : RegTone.success,
                ),
              ],
            ),
          ],
        ),
        RegSection(
          title: 'Paiements liés',
          trailing: RegButton(
            label: 'Voir tout',
            kind: RegButtonKind.text,
            onPressed: () => RentNavigation.payments(context, item.id),
          ),
        ),
        const SizedBox(height: 6),
        RegList(
          children: [
            for (final payment in payments)
              LinkedPaymentRow(
                key: ValueKey(payment.id),
                payment: payment,
                canCancel: access.canRecord,
                onCancel: () => onCancelPayment(payment.id),
              ),
            if (payments.isEmpty)
              Text(
                'Aucun paiement enregistré.',
                style: RegText.secondary(context),
              ),
          ],
        ),
        if (hasPayments) ...[
          const SizedBox(height: 10),
          const RegNote(
            text: 'Une échéance encaissée ne s’annule qu’après l’annulation de ses paiements.',
          ),
        ],
      ],
    );
  }
}
