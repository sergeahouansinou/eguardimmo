import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/services/file_rejected_exception.dart';
import '../../../../../../core/services/file_sharer.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_enums.dart';
import '../../common/models/charges_permissions.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/exercise_view.dart';
import '../models/statement_summary.dart';
import '../services/exercises_service.dart';
import '../viewmodels/exercise_viewmodel.dart';
import '../widgets/exercise_actions.dart';
import '../widgets/exercise_sections.dart';
import '../widgets/items_editor.dart';
import '../widgets/prescription_sheet.dart';

class const ExerciseScreen({super.key, final bool startEditing = false})
    extends StatefulWidget {
  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState()
    extends State<ExerciseScreen>
    with WriteReporting<ExerciseScreen> {
  late bool _editing = widget.startEditing;

  Future<void> _compute(ExerciseViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Calculer les décomptes ?',
      message: 'Chaque bail concerné reçoit un aperçu de décompte. Rien n’est envoyé aux locataires avant l’émission.',
      confirmLabel: 'Calculer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed && mounted) {
      await report(viewModel.compute, 'Décomptes calculés.');
    }
  }

  Future<void> _issue(ExerciseViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Émettre les décomptes ?',
      message: 'Les décomptes sont numérotés et figés, puis les locataires sont notifiés. Cette opération ne s’annule pas.',
      confirmLabel: 'Émettre',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => writeError = null);
    var result = await viewModel.issue();
    if (!mounted) return;
    if (result is WriteRefused && viewModel.acknowledgementRequired) {
      final acknowledged = await askPrescriptionAcknowledgement(
        context,
        message: result.message,
      );
      if (!acknowledged || !mounted) return;
      result = await viewModel.issue(acknowledge: true);
      if (!mounted) return;
    }
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Décomptes émis.')));
      case WriteRefused(:final message):
        setState(() => writeError = message);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _discard(ExerciseViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Abandonner cet exercice ?',
      message: 'Les aperçus de décomptes sont écartés. L’exercice reste consultable mais ne pourra plus être émis.',
      confirmLabel: 'Abandonner l’exercice',
    );
    if (confirmed && mounted) {
      await report(viewModel.discard, 'Exercice abandonné.');
    }
  }

  Future<void> _exportCsv(
    ExerciseViewModel viewModel,
    ExerciseView view,
  ) async {
    setState(() => writeError = null);
    final service = context.read<ExercisesService>();
    final sharer = context.read<FileSharer>();
    final fallback = 'decomptes-${view.detail.exercise.periodStart.year}.csv';
    try {
      final file = await service.statementsCsv(
        viewModel.organization,
        viewModel.id,
      );
      await sharer.share(
        file.bytes,
        fileName: file.fileName ?? fallback,
        mimeType: 'text/csv',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => writeError = ApiErrorText.of(error));
    } on FileRejectedException catch (error) {
      if (mounted) setState(() => writeError = error.message);
    }
  }

  Future<void> _openKeys(ExerciseView view) => Navigator.pushNamed<Object?>(
    context,
    ChargesRoutes.keys,
    arguments: ResourceArgs(view.detail.exercise.propertyId),
  );

  Future<void> _openStatement(
    ExerciseViewModel viewModel,
    StatementSummary statement,
  ) async {
    await Navigator.pushNamed<Object?>(
      context,
      ChargesRoutes.statement,
      arguments: ResourceArgs(statement.id),
    );
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExerciseViewModel>();
    final permissions = context.chargesPermissions;
    final choices = context.chargesChoices;
    final view = viewModel.state.dataOrNull;
    final editing = _editing && view != null && choices != null;
    return SubPageScaffold(
      title: editing ? 'Postes de l’exercice' : 'Exercice de charges',
      fallbackRoute: MoneyRoutes.exercises,
      footer: view == null || editing
          ? null
          : _footer(viewModel, view, permissions),
      body: editing
          ? ItemsEditor(
              detail: view.detail,
              choices: choices,
              organization: viewModel.organization,
              onCancel: () => setState(() => _editing = false),
              onSaved: () {
                setState(() => _editing = false);
                viewModel.load();
              },
            )
          : AsyncBody<ExerciseView>(
              state: viewModel.state,
              onRetry: viewModel.load,
              builder: (context, view) => RefreshIndicator(
                onRefresh: viewModel.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenGutter),
                  children: [
                    if (writeError case final message?) ...[
                      InlineMessage(message: message),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    ExerciseHeader(detail: view.detail, choices: choices),
                    const SizedBox(height: AppSpacing.section),
                    ExerciseAttention(
                      detail: view.detail,
                      canRetry: permissions.issue,
                      busy: viewModel.busy,
                      onRetry: (statement) => report(
                        () => viewModel.retryStatement(statement.id),
                        'Émission reprise.',
                      ),
                    ),
                    ExerciseActions(
                      detail: view.detail,
                      permissions: permissions,
                      busy: viewModel.busy,
                      handlers: (
                        edit: () => setState(() => _editing = true),
                        compute: () => _compute(viewModel),
                        discard: () => _discard(viewModel),
                        exportCsv: () => _exportCsv(viewModel, view),
                        keys: () => _openKeys(view),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.section),
                    ExerciseItems(view: view, choices: choices),
                    const SizedBox(height: AppSpacing.section),
                    ExerciseStatements(
                      detail: view.detail,
                      onOpen: (statement) =>
                          _openStatement(viewModel, statement),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget? _footer(
    ExerciseViewModel viewModel,
    ExerciseView view,
    ChargesPermissions permissions,
  ) {
    final exercise = view.detail.exercise;
    if (exercise.status == ExerciseStatus.computed && permissions.issue) {
      return AppButton(
        label: 'Émettre les décomptes',
        expanded: true,
        loading: viewModel.busy,
        onPressed: viewModel.busy ? null : () => _issue(viewModel),
      );
    }
    return null;
  }
}
