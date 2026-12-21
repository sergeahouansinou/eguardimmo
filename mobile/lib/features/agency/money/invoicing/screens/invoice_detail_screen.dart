import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/write_reporting.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';
import '../widgets/invoice_activity.dart';
import '../widgets/invoice_sections.dart';
import '../widgets/payment_sheet.dart';
import '../widgets/send_sheet.dart';

/// Fiche d'une facture, d'un brouillon ou d'un avoir : contenu et totaux du
/// serveur, règlements, avoirs liés, chronologie et actions permises.
class const InvoiceDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState()
    extends State<InvoiceDetailScreen>
    with WriteReporting<InvoiceDetailScreen> {
  InvoiceDetailViewModel get _model => context.read<InvoiceDetailViewModel>();

  DateTime get _today {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _push(String route, String id) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: ResourceArgs(id),
    );
    if (mounted) unawaited(_model.load());
  }

  Future<void> _edit(InvoiceDetail invoice) async {
    await Navigator.pushNamed<Object?>(
      context,
      InvoicingRoutes.invoiceForm,
      arguments: ResourceArgs(invoice.id),
    );
    if (mounted) unawaited(_model.load());
  }

  Future<void> _issue() async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre la facture ?',
      message:
          'Un numéro est attribué à l’émission, le PDF est figé et la '
          'facture ne peut plus être modifiée ni supprimée.',
      confirmLabel: 'Émettre la facture',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) await report(_model.issue, 'Facture émise.');
  }

  Future<void> _discard() async {
    final confirmed = await confirmAction(
      context,
      title: 'Abandonner ce brouillon ?',
      message:
          'Aucun numéro n’est consommé. Le brouillon ne sera plus '
          'modifiable ni émissible.',
      confirmLabel: 'Abandonner le brouillon',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !mounted) return;
    final done = await report(_model.discard, 'Brouillon abandonné.');
    if (done && mounted) Navigator.pop(context, true);
  }

  Future<void> _cancelPayment(InvoicePayment payment) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler ce règlement ?',
      message:
          'L’écriture est contrepassée et le reste dû est recalculé par le '
          'serveur. Rien n’est supprimé.',
      confirmLabel: 'Annuler le règlement',
      keepLabel: 'Conserver',
    );
    if (confirmed && mounted) {
      await report(() => _model.cancelPayment(payment.id), 'Règlement annulé.');
    }
  }

  Future<void> _pay(InvoiceDetail invoice) async {
    final recorded = await showPaymentSheet(
      context,
      invoice: invoice,
      today: _today,
      submit: _model.recordPayment,
    );
    if (recorded && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Règlement enregistré.')));
    }
  }

  Future<void> _send(InvoiceFile file) async {
    final sent = await showSendSheet(context, file: file, submit: _model.send);
    if (sent && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Envoi demandé.')));
    }
  }

  Future<void> _pdf(InvoiceDetail invoice) => showDocumentViewer(
    context,
    title: invoice.title,
    load: _model.pdf,
    fileName: '${invoice.number ?? invoice.id}.pdf',
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoiceDetailViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canWrite(MoneyDomain.invoices) ?? true;
    final canCredit = access?.canWrite(MoneyDomain.creditNotes) ?? true;
    final file = model.state.dataOrNull;
    final invoice = file?.invoice;
    final creditNote = invoice?.isCreditNote ?? false;
    return SubPageScaffold(
      title: invoice?.title ?? 'Pièce',
      fallbackRoute: creditNote
          ? MoneyRoutes.creditNotes
          : MoneyRoutes.invoices,
      body: RefreshIndicator(
        onRefresh: model.load,
        child: AsyncBody<InvoiceFile>(
          state: model.state,
          onRetry: model.load,
          builder: (context, file) => _Content(
            file: file,
            error: writeError,
            canWrite: canWrite,
            canCredit: canCredit,
            onEdit: () => _edit(file.invoice),
            onDiscard: _discard,
            onPdf: () => _pdf(file.invoice),
            onSend: () => _send(file),
            onCredit: () =>
                _push(InvoicingRoutes.creditNoteForm, file.invoice.id),
            onCancelPayment: _cancelPayment,
            onOpenCredit: (note) => _push(InvoicingRoutes.creditNote, note.id),
            onOpenOrigin: file.origin == null
                ? null
                : () => _push(InvoicingRoutes.invoice, file.origin!.id),
          ),
        ),
      ),
      footer: invoice == null || !canWrite
          ? null
          : invoice.isDraft && invoice.canEdit
          ? AppButton(
              label: 'Émettre la facture',
              expanded: true,
              loading: model.busy,
              onPressed: _issue,
            )
          : invoice.canRecordPayment
          ? AppButton(
              label: 'Enregistrer un règlement',
              expanded: true,
              onPressed: () => _pay(invoice),
            )
          : null,
    );
  }
}

class const _Content({
  required final InvoiceFile file,
  required final String? error,
  required final bool canWrite,
  required final bool canCredit,
  required final VoidCallback onEdit,
  required final VoidCallback onDiscard,
  required final VoidCallback onPdf,
  required final VoidCallback onSend,
  required final VoidCallback onCredit,
  required final ValueChanged<InvoicePayment> onCancelPayment,
  required final ValueChanged<InvoiceDetail> onOpenCredit,
  required final VoidCallback? onOpenOrigin,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invoice = file.invoice;
    const gap = SizedBox(height: AppSpacing.section);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (error case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        InvoiceHeader(file: file, onOpenOrigin: onOpenOrigin),
        const SizedBox(height: AppSpacing.md),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            if (invoice.canEdit && canWrite) ...[
              AppButton(
                label: 'Modifier',
                style: AppButtonStyle.ghost,
                onPressed: onEdit,
              ),
              AppButton(
                label: 'Abandonner le brouillon',
                style: AppButtonStyle.ghost,
                onPressed: onDiscard,
              ),
            ],
            if (!invoice.isDraft)
              AppButton(
                label: 'Aperçu du PDF',
                style: AppButtonStyle.ghost,
                onPressed: onPdf,
              ),
            if (invoice.canSend && canWrite)
              AppButton(
                label: invoice.sentAt == null
                    ? 'Envoyer par e-mail'
                    : 'Renvoyer par e-mail',
                style: AppButtonStyle.ghost,
                onPressed: onSend,
              ),
            if (invoice.canCredit && canCredit)
              AppButton(
                label: 'Émettre un avoir',
                style: AppButtonStyle.ghost,
                onPressed: onCredit,
              ),
          ],
        ),
        gap,
        InvoiceLinesSection(invoice: invoice),
        gap,
        InvoiceTotalsSection(file: file),
        if (!invoice.isCreditNote && !invoice.isDraft) ...[
          gap,
          PaymentsSection(
            invoice: invoice,
            onCancel: canWrite ? onCancelPayment : null,
          ),
        ],
        if (file.creditNotes.isNotEmpty) ...[
          gap,
          CreditNotesSection(
            creditNotes: file.creditNotes,
            onOpen: onOpenCredit,
          ),
        ],
        gap,
        InvoiceTimeline(file: file),
      ],
    );
  }
}
