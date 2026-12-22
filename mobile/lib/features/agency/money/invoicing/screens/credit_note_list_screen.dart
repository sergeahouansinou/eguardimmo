import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../models/credit_note_entry.dart';
import '../viewmodels/credit_notes_viewmodel.dart';
import '../widgets/credit_note_card.dart';
import '../widgets/credit_note_filter_sheet.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/invoicing_icons.dart';
import '../widgets/list_parts.dart';

/// Registre des avoirs : indicateurs, recherche, filtres locaux, une carte par
/// avoir et ses actions (voir, facture d'origine, PDF, envoi).
class const CreditNoteListScreen({super.key}) extends StatefulWidget {
  @override
  State<CreditNoteListScreen> createState() => _CreditNoteListScreenState();
}

class _CreditNoteListScreenState() extends State<CreditNoteListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  CreditNotesViewModel get _model => context.read<CreditNotesViewModel>();

  Future<void> _push(String route, {Object? arguments}) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(_model.load());
  }

  Future<void> _filter() async {
    final next = await showCreditNoteFilterSheet(context, _model.filters);
    if (next != null) _model.filter(next);
  }

  Future<void> _send(CreditNoteEntry entry) async {
    final recipient = entry.row.recipientLabel;
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.send,
      title: 'Envoyer l’avoir',
      message:
          'L’avoir ${entry.row.title} de ${entry.row.totalGross.text} sera envoyé par e-mail à $recipient. Un avoir émis ne peut ni être modifié ni supprimé.',
      confirmLabel: 'Envoyer',
    );
    if (confirmed == null || !mounted) return;
    final result = await _model.send(entry.row.id);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showInvoicingToast(
          context,
          'Avoir ${entry.row.title} envoyé à $recipient',
        );
      case WriteRefused(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      case WriteIgnored():
        break;
    }
  }

  void _menu(CreditNoteEntry entry, {required bool canWrite}) {
    final row = entry.row;
    showActionMenu(
      context,
      title: '${row.title} · ${row.recipientLabel}',
      actions: [
        MenuAction(
          icon: InvoicingIcons.view,
          label: 'Voir l’avoir',
          onSelected: () => _open(entry),
        ),
        MenuAction(
          icon: InvoicingIcons.invoice,
          label: 'Voir la facture d’origine',
          onSelected: () => _openOrigin(entry),
        ),
        MenuAction(
          icon: InvoicingIcons.download,
          label: 'Télécharger le PDF',
          onSelected: () => showDocumentViewer(
            context,
            title: row.title,
            load: () => _model.pdf(row.id),
            fileName: '${row.number ?? row.id}.pdf',
          ),
        ),
        if (canWrite)
          MenuAction(
            icon: InvoicingIcons.send,
            label: 'Envoyer par e-mail',
            onSelected: () => _send(entry),
          ),
      ],
    );
  }

  Future<void> _open(CreditNoteEntry entry) =>
      _push(InvoicingRoutes.creditNote, arguments: ResourceArgs(entry.row.id));

  Future<void> _openOrigin(CreditNoteEntry entry) =>
      _push(InvoicingRoutes.invoice, arguments: ResourceArgs(entry.origin.id));

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditNotesViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canWrite(MoneyDomain.creditNotes) ?? true;
    final shown = model.visible;
    return SubPageScaffold(
      title: 'Avoirs',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BadgedIconButton(
            icon: InvoicingIcons.filter,
            tooltip: 'Filtrer les avoirs',
            badge: model.filters.activeCount,
            onPressed: _filter,
          ),
          if (canWrite)
            AppIconButton(
              icon: InvoicingIcons.add,
              tooltip: 'Nouvel avoir',
              onPressed: () => _push(InvoicingRoutes.creditNoteForm),
            ),
        ],
      ),
      body: AsyncBody<List<CreditNoteEntry>>(
        state: model.state,
        onRetry: model.load,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KpiStrip(
              cells: [
                KpiCell(label: 'Résultats', value: '${shown.length}'),
                KpiCell(
                  label: 'Total crédité TTC',
                  value: model.visibleTotal.text,
                  tone: PillTone.success,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.sm,
                AppSpacing.screenGutter,
                AppSpacing.sm,
              ),
              child: ListSearchField(
                controller: _search,
                label: 'Rechercher un avoir',
                hint: 'Numéro, facture ou destinataire…',
                onChanged: (text) =>
                    model.filter(model.filters.copyWith(query: text)),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: model.load,
                child: shown.isEmpty
                    ? ListView(
                        children: const [
                          EmptyNotice(
                            icon: InvoicingIcons.creditNote,
                            title: 'Aucun avoir trouvé',
                            message: 'Modifiez votre recherche ou vos filtres.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.screenGutter),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final entry = shown[index];
                          return CreditNoteCard(
                            entry: entry,
                            onOpen: () => _open(entry),
                            onOpenOrigin: () => _openOrigin(entry),
                            onMore: () => _menu(entry, canWrite: canWrite),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
