import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../invoicing_route_names.dart';
import '../viewmodels/credit_note_detail_viewmodel.dart';
import '../widgets/credit_note_sections.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/invoice_sections.dart';
import '../widgets/invoicing_icons.dart';
import '../widgets/list_parts.dart';

/// Fiche d'un avoir émis : motif, lignes créditées, montants, effet sur la
/// facture d'origine ; l'avoir est figé, seuls le PDF et l'envoi sont offerts.
class const CreditNoteDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<CreditNoteDetailScreen> createState() => _CreditNoteDetailScreenState();
}

class _CreditNoteDetailScreenState() extends State<CreditNoteDetailScreen> {
  String? _error;

  CreditNoteDetailViewModel get _model =>
      context.read<CreditNoteDetailViewModel>();

  Future<void> _openOrigin(CreditNoteFile file) async {
    await Navigator.pushNamed<Object?>(
      context,
      InvoicingRoutes.invoice,
      arguments: ResourceArgs(file.origin.id),
    );
    if (mounted) unawaited(_model.load());
  }

  Future<void> _send(CreditNoteFile file) async {
    final note = file.note;
    final recipient = file.recipient?.name ?? 'son destinataire';
    final confirmed = await showDecisionDialog(
      context,
      icon: InvoicingIcons.send,
      title: 'Envoyer l’avoir',
      message:
          'L’avoir ${note.title} de ${note.totalGross.text} sera envoyé par e-mail à $recipient.',
      confirmLabel: 'Envoyer',
    );
    if (confirmed == null || !mounted) return;
    setState(() => _error = null);
    final result = await _model.send();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showInvoicingToast(context, 'Avoir envoyé à $recipient');
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditNoteDetailViewModel>();
    final access = context.watch<MoneyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canWrite(MoneyDomain.creditNotes) ?? true;
    final file = model.state.dataOrNull;
    return SubPageScaffold(
      title: 'Avoir',
      fallbackRoute: MoneyRoutes.creditNotes,
      body: RefreshIndicator(
        onRefresh: model.load,
        child: AsyncBody<CreditNoteFile>(
          state: model.state,
          onRetry: model.load,
          builder: (context, file) {
            const gap = SizedBox(height: AppSpacing.section);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                CreditNoteHeader(
                  file: file,
                  onOpenOrigin: () => _openOrigin(file),
                ),
                gap,
                InvoiceLinesSection(
                  invoice: file.note,
                  title: 'Lignes créditées',
                ),
                gap,
                CreditNoteTotals(file: file),
                gap,
                CreditImputation(file: file),
                const SizedBox(height: AppSpacing.md),
                const InfoNote(
                  text: 'Un avoir émis est figé : il ne peut être ni modifié ni supprimé. Pour corriger, émettez un nouvel avoir.',
                ),
                if (_error case final message?) ...[
                  const SizedBox(height: AppSpacing.md),
                  InlineMessage(message: message),
                ],
              ],
            );
          },
        ),
      ),
      footer: file == null
          ? null
          : InvoicingDock(
              leading: [
                if (canWrite)
                  DockAction(
                    icon: InvoicingIcons.send,
                    label: file.note.sentAt == null
                        ? 'Envoyer par e-mail'
                        : 'Renvoyer par e-mail',
                    onPressed: () => _send(file),
                  ),
              ],
              primary: AppDockButton(
                label: 'Télécharger le PDF',
                icon: InvoicingIcons.download,
                onPressed: () => showDocumentViewer(
                  context,
                  title: file.note.title,
                  load: _model.pdf,
                  fileName: '${file.note.number ?? file.note.id}.pdf',
                ),
              ),
              trailing: [
                DockAction(
                  icon: InvoicingIcons.invoice,
                  label: 'Facture d’origine',
                  onPressed: () => _openOrigin(file),
                ),
              ],
            ),
    );
  }
}
