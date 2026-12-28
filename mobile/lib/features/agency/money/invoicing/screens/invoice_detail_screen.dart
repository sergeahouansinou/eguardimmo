import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/models/money.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/invoice_detail_content.dart';
import '../widgets/invoicing_icons.dart';
import '../widgets/payment_sheet.dart';

/// Fiche d'une facture ou d'un brouillon : cartouche, lignes, totaux du
/// serveur, règlements, avoirs liés et actions permises dans le pied.
class const InvoiceDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState() extends State<InvoiceDetailScreen> {
  String? _error;
  bool _payRequested = false;
  bool _argumentsRead = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argumentsRead) return;
    _argumentsRead = true;
    _payRequested =
        ModalRoute.of(context)?.settings.arguments is PayInvoiceArgs;
  }

  void _payOnArrival(InvoiceDetail invoice, {required bool canWrite}) {
    if (!_payRequested) return;
    _payRequested = false;
    if (!canWrite || !invoice.status.isOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_pay(invoice));
    });
  }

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

  Future<bool> _run(
    Future<WriteResult> Function() action,
    String Function() success,
  ) async {
    setState(() => _error = null);
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case WriteDone():
        showInvoicingToast(context, success());
        return true;
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
    return false;
  }

  Future<void> _issue() async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.invoice,
      title: 'Émettre la facture',
      message: 'Un numéro est attribué à l’émission, le PDF est figé et la facture ne peut plus être modifiée ni supprimée.',
      confirmLabel: 'Émettre',
    );
    if (confirmed == null || !mounted) return;
    await _run(_model.issue, () => 'Facture émise');
  }

  Future<void> _discard() async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.discard,
      title: 'Abandonner le brouillon',
      message: 'Le brouillon est abandonné sans numéro consommé : aucune trace dans la numérotation.',
      confirmLabel: 'Confirmer',
      danger: true,
    );
    if (confirmed == null || !mounted) return;
    if (await _run(_model.discard, () => 'Brouillon abandonné') && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _edit(InvoiceDetail invoice) async {
    await Navigator.pushNamed<Object?>(
      context,
      InvoicingRoutes.invoiceForm,
      arguments: ResourceArgs(invoice.id),
    );
    if (mounted) unawaited(_model.load());
  }

  Future<void> _send(InvoiceFile file) async {
    final recipient = file.recipient?.name ?? 'son destinataire';
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.send,
      title: 'Envoyer par e-mail',
      message: 'La facture sera envoyée par e-mail à $recipient.',
      confirmLabel: 'Envoyer',
    );
    if (confirmed == null || !mounted) return;
    await _run(_model.send, () => 'Facture envoyée à $recipient');
  }

  Future<void> _cancelPayment(InvoicePayment payment) async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.warning,
      title: 'Annuler le règlement',
      message:
          'Annuler le règlement ${payment.reference ?? 'sans référence'} de ${payment.amount.text} ? Le reste dû est recalculé ; rien n’est supprimé.',
      confirmLabel: 'Confirmer',
      danger: true,
    );
    if (confirmed == null || !mounted) return;
    await _run(
      () => _model.cancelPayment(payment.id),
      () => 'Règlement annulé',
    );
  }

  Future<void> _cancelInvoice(InvoiceFile file) async {
    final invoice = file.invoice;
    final reason = await showDecisionDialog(
      context,
      icon: InvoicingIcons.warning,
      title: 'Annuler la facture',
      message:
          'Un avoir de ${(invoice.outstanding ?? invoice.totalGross).text} sera émis pour le solde créditable. La facture passera au statut Annulée.',
      confirmLabel: 'Confirmer',
      danger: true,
      reasonLabel: 'Motif de l’avoir',
      reasonHint: 'Ex. erreur de saisie, annulation du client…',
    );
    if (reason == null || !mounted) return;
    await _run(
      () => _model.cancelInvoice(reason),
      () => 'Avoir ${_model.creditNote?.title ?? ''} émis · facture annulée',
    );
  }

  Future<void> _pay(InvoiceDetail invoice) async {
    final owed = invoice.outstanding?.minor ?? 0;
    int? paid;
    final recorded = await showPaymentSheet(
      context,
      invoice: invoice,
      today: _today,
      submit: (input) {
        paid = input.amount;
        return _model.recordPayment(input);
      },
    );
    if (!recorded || !mounted) return;
    final amount = Money(paid ?? 0, invoice.currency).text;
    showInvoicingToast(
      context,
      'Règlement de $amount enregistré'
      '${paid == owed ? ' · facture payée' : ''}',
    );
  }

  Future<void> _pdf(InvoiceDetail invoice) => showDocumentViewer(
    context,
    title: invoice.title,
    load: _model.pdf,
    fileName: '${invoice.number ?? invoice.id}.pdf',
  );

  InvoicingDock _dock(
    InvoiceDetail invoice, {
    required bool canWrite,
    required bool canCredit,
  }) {
    if (invoice.isDraft) {
      return InvoicingDock(
        leading: [
          DockAction(
            icon: Icons.edit_outlined,
            label: 'Modifier',
            onPressed: () => _edit(invoice),
          ),
        ],
        primary: AppDockButton(label: 'Émettre la facture', onPressed: _issue),
        trailing: [
          DockAction(
            icon: InvoicingIcons.discard,
            label: 'Abandonner',
            danger: true,
            onPressed: _discard,
          ),
        ],
      );
    }
    return InvoicingDock(
      leading: [
        if (canCredit && invoice.canCredit)
          DockAction(
            icon: InvoicingIcons.creditNote,
            label: 'Émettre un avoir',
            onPressed: () => _push(InvoicingRoutes.creditNoteForm, invoice.id),
          ),
      ],
      primary: canWrite && invoice.status.isOpen
          ? AppDockButton(
              label: 'Enregistrer un règlement',
              icon: InvoicingIcons.payment,
              onPressed: () => _pay(invoice),
            )
          : null,
      trailing: [
        DockAction(
          icon: InvoicingIcons.download,
          label: 'PDF',
          onPressed: () => _pdf(invoice),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoiceDetailViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canWrite(MoneyDomain.invoices) ?? true;
    final canCredit = access?.canWrite(MoneyDomain.creditNotes) ?? true;
    final invoice = model.state.dataOrNull?.invoice;
    if (invoice != null) _payOnArrival(invoice, canWrite: canWrite);
    return SubPageScaffold(
      title: 'Facture',
      fallbackRoute: MoneyRoutes.invoices,
      body: RefreshIndicator(
        onRefresh: model.load,
        child: AsyncBody<InvoiceFile>(
          state: model.state,
          onRetry: model.load,
          builder: (context, file) => InvoiceDetailContent(
            file: file,
            error: _error,
            canWrite: canWrite,
            canCredit: canCredit,
            onSend: () => _send(file),
            onCancelInvoice: () => _cancelInvoice(file),
            onCancelPayment: _cancelPayment,
            onOpenCredit: (note) => _push(InvoicingRoutes.creditNote, note.id),
          ),
        ),
      ),
      footer: invoice == null
          ? null
          : _dock(invoice, canWrite: canWrite, canCredit: canCredit),
    );
  }
}
