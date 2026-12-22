import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/documents/document_viewer.dart';
import '../../../../../../core/reauth/reauth_guard.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../../money_route_names.dart';
import '../../common/models/charges_enums.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/expense_input.dart';
import '../models/expense_view.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../widgets/cancel_dialog.dart';
import '../widgets/expense_buttons.dart';
import '../widgets/expense_icons.dart';
import '../widgets/expense_summary_card.dart';
import '../widgets/form/fieldset.dart';
import '../widgets/proof_picker.dart';
import '../widgets/proof_tiles.dart';

/// Fiche d'une dépense. Une dépense passée au grand livre ne se modifie
/// plus : on lui joint un justificatif ou on l'annule.
class const ExpenseScreen({super.key}) extends StatefulWidget {
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState()
    extends State<ExpenseScreen>
    with WriteReporting<ExpenseScreen> {
  static const _missingProof =
      'Joignez un fichier PDF ou une image (10 Mo maximum).';

  ExpenseDocument? _pending;
  String? _proofError;

  Future<void> _addProof() async {
    final source = await askProofSource(context);
    if (source == null || !mounted) return;
    final pick = await pickProof(context, source);
    if (!mounted) return;
    switch (pick) {
      case ProofPicked(:final document):
        setState(() {
          _pending = document;
          _proofError = null;
        });
      case ProofRefused(:final message):
        setState(() => _proofError = message);
      case null:
        break;
    }
  }

  Future<void> _saveProof(ExpenseViewModel viewModel) async {
    final document = _pending;
    if (document == null) {
      setState(() => _proofError = _missingProof);
      return;
    }
    final saved = await report(
      () => viewModel.attach(document),
      'Justificatif enregistré',
    );
    if (saved && mounted) setState(() => _pending = null);
  }

  Future<void> _approve(ExpenseViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Valider cette dépense ?',
      message:
          'La dépense est enregistrée et son écriture comptable est passée. '
          'Cette opération demande une preuve d’identité.',
      confirmLabel: 'Valider',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () =>
          viewModel.approve((action) => ReauthGuard.runWrite(context, action)),
      'Dépense validée',
    );
  }

  Future<void> _cancel(ExpenseViewModel viewModel, ExpenseView view) async {
    final expense = view.expense;
    final amount = expense.totalGross.text;
    final reason = await askCancelReason(
      context,
      message: expense.posted
          ? 'La dépense de $amount sera extournée au grand livre. '
                'Cette action est définitive.'
          : 'La dépense de $amount sera annulée. Cette action est définitive.',
      hint: 'Ex. montant erroné',
    );
    if (reason == null || !mounted) return;
    await report(
      () => viewModel.cancel(
        reason,
        (action) => ReauthGuard.runWrite(context, action),
      ),
      expense.posted
          ? 'Dépense annulée, écriture extournée'
          : 'Dépense annulée',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpenseViewModel>();
    final permissions = context.chargesPermissions;
    final choices = context.chargesChoices;
    final view = viewModel.state.dataOrNull;
    final expense = view?.expense;
    final editable =
        expense != null && expense.acceptsFiles && permissions.write;
    return SubPageScaffold(
      title: 'Dépense',
      fallbackRoute: MoneyRoutes.expenses,
      footer: editable
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                if (expense.awaitsApproval && permissions.approve)
                  AppButton(
                    label: 'Valider la dépense',
                    style: AppButtonStyle.outline,
                    expanded: true,
                    onPressed: viewModel.busy
                        ? null
                        : () => _approve(viewModel),
                  ),
                ExpensePrimaryButton(
                  label: 'Enregistrer le justificatif',
                  loading: viewModel.busy,
                  onPressed: viewModel.busy
                      ? null
                      : () => _saveProof(viewModel),
                ),
                Center(
                  child: ExpenseTextAction(
                    label: 'Annuler cette dépense',
                    icon: ExpenseIcons.cancel,
                    danger: true,
                    onPressed: viewModel.busy
                        ? null
                        : () => _cancel(viewModel, view!),
                  ),
                ),
              ],
            )
          : null,
      body: AsyncBody<ExpenseView>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, view) {
          final expense = view.expense;
          return RefreshIndicator(
            onRefresh: viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (writeError case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.md),
                ],
                ExpenseSummaryCard(view: view, choices: choices),
                const SizedBox(height: AppSpacing.md),
                if (expense.status != ExpenseStatus.cancelled)
                  FieldNote(
                    icon: ExpenseIcons.lock,
                    text: expense.posted
                        ? 'Une dépense enregistrée au grand livre ne se '
                              'modifie plus. Ajoutez un justificatif, ou '
                              'annulez-la : l’écriture est alors extournée et '
                              'vous pouvez la saisir à nouveau.'
                        : 'Cette dépense attend une seconde validation : '
                              'aucune écriture n’est passée tant qu’elle n’est '
                              'pas validée. Ajoutez un justificatif, ou '
                              'annulez-la.',
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Justificatifs',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                if (expense.files.isEmpty && _pending == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      'Aucun justificatif joint.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                if (expense.files.isNotEmpty || _pending != null)
                  ExpenseFieldset(
                    children: [
                      for (final (index, id) in expense.files.indexed)
                        ProofFileTile(
                          icon: ExpenseIcons.ledger,
                          title: 'Justificatif ${index + 1}',
                          onOpen: () => showDocumentViewer(
                            context,
                            title: 'Justificatif ${index + 1}',
                            load: () => viewModel.file(id),
                          ),
                        ),
                      if (_pending case final document?)
                        ProofFileTile(
                          icon: ExpenseIcons.attach,
                          title: document.label,
                          subtitle:
                              '${Formatters.fileSize(document.bytes.length)} · à enregistrer',
                          removeTooltip: 'Retirer le fichier',
                          onRemove: () => setState(() => _pending = null),
                        ),
                    ],
                  ),
                if (editable && _pending == null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ProofAddButton(
                    label: 'Ajouter un justificatif',
                    onPressed: viewModel.busy ? null : _addProof,
                  ),
                ],
                if (_proofError case final message?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  FieldError(message),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
