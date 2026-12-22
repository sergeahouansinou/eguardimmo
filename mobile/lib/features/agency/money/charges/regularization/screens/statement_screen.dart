import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/documents/document_viewer.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_enums.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/statement_view.dart';
import '../services/statements_service.dart';
import '../viewmodels/statement_viewmodel.dart';
import '../widgets/detail/statement_charges.dart';
import '../widgets/detail/statement_header_card.dart';
import '../widgets/detail/statement_status_card.dart';
import '../widgets/detail/statement_view_sheet.dart';
import '../widgets/shared/reg_action_button.dart';
import '../widgets/shared/regularization_icons.dart';
import '../widgets/statement_sections.dart';
import '../widgets/statement_sheets.dart';

class const StatementScreen({super.key}) extends StatefulWidget {
  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState()
    extends State<StatementScreen>
    with WriteReporting<StatementScreen> {
  Future<void> _openPdf(StatementViewModel viewModel, StatementView view) {
    final service = context.read<StatementsService>();
    final number = view.statement.summary.number ?? 'apercu';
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
      await report(
        () => viewModel.recordPlan(plan),
        'Plan en 12 mensualités enregistré',
      );
    }
  }

  Future<void> _rectify(StatementViewModel viewModel) async {
    final reason = await askRectificationReason(context);
    if (reason == null || !mounted) return;
    final done = await report(
      () => viewModel.rectify(reason),
      'Décompte rectifié, nouveau calcul créé',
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
      title: 'Régularisation',
      fallbackRoute: MoneyRoutes.exercises,
      body: AsyncBody<StatementView>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, view) {
          final statement = view.statement;
          final summary = statement.summary;
          final busy = viewModel.busy;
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
                if (summary.failureText case final text?) ...[
                  InlineMessage(message: text),
                  const SizedBox(height: AppSpacing.md),
                ],
                StatementHeaderCard(view: view, choices: choices),
                const SizedBox(height: AppSpacing.lg),
                StatementStatusCard(statement: statement),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    RegActionButton(
                      label: 'Voir le décompte',
                      icon: RegIcons.document,
                      onPressed: () => showStatementBreakdown(
                        context,
                        statement: statement,
                        choices: choices,
                      ),
                    ),
                    if (statement.canPlan && permissions.issue)
                      RegActionButton(
                        label: 'Plan 12 mois',
                        icon: RegIcons.calendar,
                        onPressed: busy ? null : () => _plan(viewModel),
                      ),
                    if (statement.issued && permissions.issue)
                      RegActionButton(
                        label: 'Rectifier',
                        icon: RegIcons.rectify,
                        onPressed: busy ? null : () => _rectify(viewModel),
                      ),
                    if (statement.issued)
                      RegActionButton(
                        label: 'Voir le PDF',
                        icon: RegIcons.document,
                        onPressed: busy
                            ? null
                            : () => _openPdf(viewModel, view),
                      ),
                    if (summary.status == StatementStatus.failed &&
                        permissions.issue)
                      RegActionButton(
                        label: 'Reprendre l’émission',
                        icon: RegIcons.rectify,
                        onPressed: busy
                            ? null
                            : () =>
                                  report(viewModel.retry, 'Émission reprise.'),
                      ),
                    RegActionButton(
                      label: 'Voir l’exercice',
                      icon: RegIcons.calendar,
                      onPressed: () => Navigator.pushNamed<Object?>(
                        context,
                        ChargesRoutes.exercise,
                        arguments: ResourceArgs(summary.exerciseId),
                      ),
                    ),
                  ],
                ),
                StatementCharges(view: view, choices: choices),
                const SizedBox(height: AppSpacing.section),
                StatementFiles(
                  statement: statement,
                  canShare: permissions.issue,
                  busy: busy,
                  onToggle: (file, visible) => report(
                    () => viewModel.shareFile(file.id, visible: visible),
                    visible
                        ? 'Justificatif visible du locataire.'
                        : 'Justificatif masqué au locataire.',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
