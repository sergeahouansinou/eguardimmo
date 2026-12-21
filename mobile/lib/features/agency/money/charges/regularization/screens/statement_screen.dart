import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/documents/document_viewer.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/action_row.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_enums.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/statement.dart';
import '../services/statements_service.dart';
import '../viewmodels/statement_viewmodel.dart';
import '../widgets/statement_sections.dart';
import '../widgets/statement_sheets.dart';

class const StatementScreen({super.key}) extends StatefulWidget {
  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState()
    extends State<StatementScreen>
    with WriteReporting<StatementScreen> {
  Future<void> _openPdf(StatementViewModel viewModel, Statement statement) {
    final service = context.read<StatementsService>();
    final number = statement.summary.number ?? 'apercu';
    return showDocumentViewer(
      context,
      title: 'Décompte $number',
      fileName: 'decompte-$number.pdf',
      load: () => service.pdf(viewModel.organization, viewModel.id),
    );
  }

  Future<void> _plan(StatementViewModel viewModel) async {
    final plan = await askInstallmentPlan(context);
    if (plan != null && mounted) {
      await report(() => viewModel.recordPlan(plan), 'Échéancier enregistré.');
    }
  }

  Future<void> _rectify(StatementViewModel viewModel) async {
    final reason = await askRectificationReason(context);
    if (reason == null || !mounted) return;
    final done = await report(
      () => viewModel.rectify(reason),
      'Rectification ouverte.',
    );
    final id = viewModel.rectificationId;
    if (done && id != null && mounted) {
      await Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        ChargesRoutes.exercise,
        arguments: ResourceArgs(id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementViewModel>();
    final permissions = context.chargesPermissions;
    final choices = context.chargesChoices;
    return SubPageScaffold(
      title: 'Décompte',
      fallbackRoute: ChargesRoutes.statements,
      body: AsyncBody<Statement>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, statement) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (writeError case final message?) ...[
                InlineMessage(message: message),
                const SizedBox(height: AppSpacing.md),
              ],
              if (statement.summary.failureText case final text?) ...[
                InlineMessage(message: text),
                const SizedBox(height: AppSpacing.md),
              ],
              StatementFacts(statement),
              const SizedBox(height: AppSpacing.lg),
              _Actions(
                statement: statement,
                canIssue: permissions.issue,
                busy: viewModel.busy,
                onPdf: () => _openPdf(viewModel, statement),
                onRetry: () => report(viewModel.retry, 'Émission reprise.'),
                onPlan: () => _plan(viewModel),
                onRectify: () => _rectify(viewModel),
                onExercise: () => Navigator.pushNamed<Object?>(
                  context,
                  ChargesRoutes.exercise,
                  arguments: ResourceArgs(statement.summary.exerciseId),
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              StatementLines(statement: statement, choices: choices),
              const SizedBox(height: AppSpacing.section),
              StatementFiles(
                statement: statement,
                canShare: permissions.issue,
                busy: viewModel.busy,
                onToggle: (file, visible) => report(
                  () => viewModel.shareFile(file.id, visible: visible),
                  visible
                      ? 'Justificatif visible du locataire.'
                      : 'Justificatif masqué au locataire.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Actions({
  required final Statement statement,
  required final bool canIssue,
  required final bool busy,
  required final VoidCallback onPdf,
  required final VoidCallback onRetry,
  required final VoidCallback onPlan,
  required final VoidCallback onRectify,
  required final VoidCallback onExercise,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failed = statement.summary.status == StatementStatus.failed;
    return ActionRow(
      alignment: WrapAlignment.start,
      children: [
        if (statement.issued)
          AppButton(
            label: 'Voir le PDF',
            style: AppButtonStyle.outline,
            onPressed: busy ? null : onPdf,
          ),
        if (failed && canIssue)
          AppButton(
            label: 'Reprendre l’émission',
            loading: busy,
            onPressed: busy ? null : onRetry,
          ),
        if (statement.canPlan && canIssue)
          AppButton(
            label: 'Échelonner le solde',
            style: AppButtonStyle.outline,
            onPressed: busy ? null : onPlan,
          ),
        if (statement.issued && canIssue)
          AppButton(
            label: 'Rectifier',
            style: AppButtonStyle.outline,
            onPressed: busy ? null : onRectify,
          ),
        AppButton(
          label: 'Voir l’exercice',
          style: AppButtonStyle.ghost,
          onPressed: onExercise,
        ),
      ],
    );
  }
}
