import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/documents/document_viewer.dart';
import '../../../../../../core/reauth/reauth_guard.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/services/photo_picker.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../charges_route_names.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/expense_input.dart';
import '../models/expense_view.dart';
import '../viewmodels/expense_viewmodel.dart';
import '../widgets/cancel_sheet.dart';
import '../widgets/expense_sections.dart';
import '../widgets/proof_photo_zone.dart';

class const ExpenseScreen({super.key}) extends StatefulWidget {
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState()
    extends State<ExpenseScreen>
    with WriteReporting<ExpenseScreen> {
  String? _uploadError;

  Future<void> _approve(ExpenseViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Valider cette dépense ?',
      message: 'La dépense est enregistrée et son écriture comptable est passée. Cette opération demande une preuve d’identité.',
      confirmLabel: 'Valider',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await report(
      () =>
          viewModel.approve((action) => ReauthGuard.runWrite(context, action)),
      'Dépense validée.',
    );
  }

  Future<void> _cancel(ExpenseViewModel viewModel) async {
    final reason = await askCancelReason(context);
    if (reason == null || !mounted) return;
    await report(
      () => viewModel.cancel(
        reason,
        (action) => ReauthGuard.runWrite(context, action),
      ),
      'Dépense annulée.',
    );
  }

  Future<void> _pick(ExpenseViewModel viewModel, PhotoSource source) async {
    setState(() => _uploadError = null);
    final photo = await context.read<PhotoPicker>().pick(source);
    if (photo == null || !mounted) return;
    final document = ExpenseDocument.tryOf(photo.bytes);
    if (document == null) {
      setState(() => _uploadError = 'Ce format d’image n’est pas accepté.');
      return;
    }
    await report(() => viewModel.attach(document), 'Justificatif ajouté.');
  }

  Future<void> _openFile(
    ExpenseViewModel viewModel,
    String fileId,
    int position,
  ) => showDocumentViewer(
    context,
    title: 'Justificatif $position',
    load: () => viewModel.file(fileId),
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpenseViewModel>();
    final permissions = context.chargesPermissions;
    final choices = context.chargesChoices;
    return SubPageScaffold(
      title: 'Dépense',
      fallbackRoute: ChargesRoutes.expenseRegister,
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
                ExpenseHeader(view: view, choices: choices),
                const SizedBox(height: AppSpacing.section),
                ExpenseFiles(
                  files: expense.files,
                  onOpen: (id, position) => _openFile(viewModel, id, position),
                ),
                if (expense.acceptsFiles && permissions.write) ...[
                  const SizedBox(height: AppSpacing.md),
                  ProofPhotoZone(
                    title: 'Ajouter un justificatif',
                    busy: viewModel.busy,
                    error: _uploadError,
                    onPick: (source) => _pick(viewModel, source),
                  ),
                ],
                const SizedBox(height: AppSpacing.section),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    if (expense.awaitsApproval && permissions.approve)
                      AppButton(
                        label: 'Valider la dépense',
                        expanded: true,
                        loading: viewModel.busy,
                        onPressed: viewModel.busy
                            ? null
                            : () => _approve(viewModel),
                      ),
                    AppButton(
                      label: 'Clés de répartition du bien',
                      style: AppButtonStyle.outline,
                      expanded: true,
                      onPressed: () => Navigator.pushNamed<Object?>(
                        context,
                        ChargesRoutes.keys,
                        arguments: ResourceArgs(expense.propertyId),
                      ),
                    ),
                    if (expense.cancellable && permissions.write)
                      AppButton(
                        label: 'Annuler la dépense',
                        style: AppButtonStyle.danger,
                        expanded: true,
                        onPressed: viewModel.busy
                            ? null
                            : () => _cancel(viewModel),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
