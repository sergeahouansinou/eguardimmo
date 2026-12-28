import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_overview.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../viewmodels/invoices_viewmodel.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/invoice_cards.dart';
import '../widgets/invoice_kpis.dart';
import '../widgets/invoicing_icons.dart';
import '../widgets/list_parts.dart';
import '../widgets/new_draft_sheet.dart';
import '../widgets/status_select.dart';

/// Factures : statut en en-tête, indicateurs du serveur, recherche côté
/// serveur, une carte par facture et ses actions rapides.
class const InvoiceListScreen({super.key}) extends StatefulWidget {
  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState() extends State<InvoiceListScreen> {
  static const _searchDelay = Duration(milliseconds: 400);

  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  InvoicesViewModel get _model => context.read<InvoicesViewModel>();

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () {
      if (mounted) unawaited(_model.search(text));
    });
  }

  Future<void> _push(String route, {Object? arguments}) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(_model.load());
  }

  Future<void> _create() async {
    final created = await showNewDraftSheet(context);
    if (created == null || !mounted) return;
    showInvoicingToast(context, 'Brouillon créé pour ${created.recipient}');
    unawaited(_model.load());
  }

  Future<void> _run(
    Future<WriteResult> Function() action,
    String Function() success,
  ) async {
    final result = await action();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showInvoicingToast(context, success());
      case WriteRefused(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      case WriteIgnored():
        break;
    }
  }

  Future<void> _issue(InvoiceRow row) async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.invoice,
      title: 'Émettre la facture',
      message: 'Un numéro est attribué à l’émission, le PDF est figé et la facture ne peut plus être modifiée ni supprimée.',
      confirmLabel: 'Émettre',
    );
    if (confirmed == null || !mounted) return;
    await _run(() => _model.issue(row.id), () {
      final invoice = _model.issued;
      final due = invoice?.dueOn;
      return 'Facture ${invoice?.title ?? ''} émise'
          '${due == null ? '' : ' · échéance ${Formatters.dateLong(due)}'}';
    });
  }

  Future<void> _discard(InvoiceRow row) async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.discard,
      title: 'Abandonner le brouillon',
      message: 'Le brouillon est abandonné sans numéro consommé : aucune trace dans la numérotation.',
      confirmLabel: 'Confirmer',
      danger: true,
    );
    if (confirmed == null || !mounted) return;
    await _run(() => _model.discard(row.id), () => 'Brouillon abandonné');
  }

  Future<void> _send(InvoiceRow row) async {
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.send,
      title: 'Envoyer par e-mail',
      message: '${row.title} sera envoyée par e-mail à ${row.recipientLabel}.',
      confirmLabel: 'Envoyer',
    );
    if (confirmed == null || !mounted) return;
    await _run(
      () => _model.send(row.id),
      () => 'Facture envoyée à ${row.recipientLabel}',
    );
  }

  Future<void> _cancel(InvoiceRow row) async {
    final reason = await showDecisionDialog(
      context,
      icon: InvoicingIcons.cancel,
      title: 'Annuler la facture',
      message:
          'Un avoir total sera émis pour ${row.title}. La facture passera au statut Annulée ; elle n’est jamais supprimée.',
      confirmLabel: 'Confirmer',
      danger: true,
      reasonLabel: 'Motif de l’avoir',
      reasonHint: 'Ex. Facture émise par erreur',
    );
    if (reason == null || !mounted) return;
    await _run(
      () => _model.cancel(row.id, reason),
      () => 'Avoir ${_model.creditNote?.title ?? ''} émis · facture annulée',
    );
  }

  Future<void> _pdf(InvoiceRow row) => showDocumentViewer(
    context,
    title: row.title,
    load: () => _model.pdf(row.id),
    fileName: '${row.number ?? row.id}.pdf',
  );

  void _menu(
    InvoiceRow row, {
    required bool canWrite,
    required bool canCredit,
  }) {
    final open = row.status.isOpen && (row.outstanding?.minor ?? 0) > 0;
    showActionMenu(
      context,
      title: row.title,
      actions: [
        MenuAction(
          icon: InvoicingIcons.view,
          label: 'Voir la facture',
          onSelected: () => _open(row),
        ),
        if (canWrite && open)
          MenuAction(
            icon: InvoicingIcons.payment,
            label: 'Enregistrer un règlement',
            onSelected: () => _push(
              InvoicingRoutes.invoice,
              arguments: PayInvoiceArgs(row.id),
            ),
          ),
        if (canCredit && open)
          MenuAction(
            icon: InvoicingIcons.creditNote,
            label: 'Émettre un avoir',
            onSelected: () => _push(
              InvoicingRoutes.creditNoteForm,
              arguments: ResourceArgs(row.id),
            ),
          ),
        if (canWrite && row.isDraft)
          MenuAction(
            icon: InvoicingIcons.invoice,
            label: 'Émettre la facture',
            onSelected: () => _issue(row),
          ),
        if (!row.isDraft)
          MenuAction(
            icon: InvoicingIcons.download,
            label: 'Télécharger le PDF',
            onSelected: () => _pdf(row),
          ),
        if (canWrite && !row.isDraft && row.status.isEmitted)
          MenuAction(
            icon: InvoicingIcons.send,
            label: 'Envoyer par e-mail',
            onSelected: () => _send(row),
          ),
        if (canWrite && row.status == InvoiceStatus.issued && canCredit)
          MenuAction(
            icon: InvoicingIcons.cancel,
            label: 'Annuler la facture (avoir total)',
            danger: true,
            onSelected: () => _cancel(row),
          ),
        if (canWrite && row.isDraft)
          MenuAction(
            icon: InvoicingIcons.discard,
            label: 'Abandonner le brouillon',
            danger: true,
            onSelected: () => _discard(row),
          ),
      ],
    );
  }

  Future<void> _open(InvoiceRow row) =>
      _push(InvoicingRoutes.invoice, arguments: ResourceArgs(row.id));

  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoicesViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canWrite(MoneyDomain.invoices) ?? true;
    final canCredit = access?.canWrite(MoneyDomain.creditNotes) ?? true;
    final overview = model.overview;
    return SubPageScaffold(
      title: 'Factures',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusSelect<InvoiceScope>(
            options: [
              for (final scope in InvoiceScope.invoiceFilters)
                (scope.label, scope),
            ],
            selected: model.query.scope,
            onChanged: (scope) => unawaited(model.selectScope(scope)),
          ),
          if (canWrite)
            AppIconButton(
              icon: InvoicingIcons.add,
              tooltip: 'Nouvelle facture',
              onPressed: _create,
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (overview != null) InvoiceKpis(overview: overview),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.sm,
              AppSpacing.screenGutter,
              AppSpacing.sm,
            ),
            child: ListSearchField(
              controller: _search,
              label: 'Rechercher une facture',
              hint: 'Numéro de facture ou destinataire…',
              onChanged: _onSearch,
            ),
          ),
          Expanded(
            child: AsyncBody<InvoiceOverview>(
              state: model.state,
              onRetry: model.load,
              builder: (context, _) => RefreshIndicator(
                onRefresh: model.load,
                child: model.rows.isEmpty
                    ? ListView(
                        children: const [
                          EmptyNotice(
                            icon: InvoicingIcons.emptyInvoice,
                            title: 'Aucune facture trouvée',
                            message: 'Modifiez votre recherche ou le statut.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.screenGutter),
                        itemCount: model.rows.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final row = model.rows[index];
                          return InvoiceCard(
                            row: row,
                            onOpen: () => _open(row),
                            onMore: () => _menu(
                              row,
                              canWrite: canWrite,
                              canCredit: canCredit,
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
