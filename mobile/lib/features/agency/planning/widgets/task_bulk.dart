import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../viewmodels/tasks_viewmodel.dart';
import 'picker_fields.dart';

typedef ReportWrite = Future<bool> Function(
  Future<WriteResult> Function() action,
  String success,
);

String _count(int n, String adjective) =>
    n == 1 ? '1 tâche $adjective' : '$n tâches ${adjective}s';

/// Barre d'actions de la sélection multiple : terminer, reporter, assigner.
class const TaskBulkBar({
  super.key,
  required final TasksViewModel viewModel,
  required final DateTime today,
  required final ReportWrite report,
}) extends StatelessWidget {
  Future<void> _complete(BuildContext context) async {
    final n = viewModel.selected.length;
    final confirmed = await confirmAction(
      context,
      title: n == 1 ? 'Terminer cette tâche ?' : 'Terminer $n tâches ?',
      message:
          'Toutes sont terminées ensemble, ou aucune si l’une est refusée.',
      confirmLabel: 'Terminer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (confirmed) {
      await report(viewModel.completeSelected, '${_count(n, 'terminée')}.');
    }
  }

  Future<void> _postpone(BuildContext context) async {
    final n = viewModel.selected.length;
    final due = await showAppSheet<DateTime>(
      context,
      builder: (_) => _PostponeSheet(
        title: n == 1 ? 'Reporter 1 tâche' : 'Reporter $n tâches',
        initial: DateTime(today.year, today.month, today.day + 1),
        first: today,
      ),
    );
    if (due != null) {
      await report(
        () => viewModel.postponeSelected(due),
        '${_count(n, 'reportée')}.',
      );
    }
  }

  Future<void> _assign(BuildContext context) async {
    final n = viewModel.selected.length;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final members = await viewModel.assignableMembers();
      if (!context.mounted) return;
      final chosen = await showChoiceSheet<String>(
        context,
        title: n == 1 ? 'Assigner 1 tâche à' : 'Assigner $n tâches à',
        options: [
          for (final member in members)
            ChoiceOption(value: member.userId, label: member.name),
        ],
      );
      if (chosen?.value case final userId?) {
        await report(
          () => viewModel.assignSelected(userId),
          '${_count(n, 'assignée')}.',
        );
      }
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(ApiErrorText.of(error))));
    } on FormatException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Liste des membres illisible.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = viewModel.selected.length;
    return ActionRow(
      children: [
        AppButton(
          label: 'Terminer ($n)',
          loading: viewModel.busy,
          onPressed: n == 0 ? null : () => _complete(context),
        ),
        AppButton(
          label: 'Reporter',
          style: AppButtonStyle.outline,
          onPressed: n == 0 || viewModel.busy ? null : () => _postpone(context),
        ),
        AppButton(
          label: 'Assigner',
          style: AppButtonStyle.outline,
          onPressed: n == 0 || viewModel.busy ? null : () => _assign(context),
        ),
        AppButton(
          label: 'Annuler',
          style: AppButtonStyle.ghost,
          onPressed: viewModel.clearSelection,
        ),
      ],
    );
  }
}

class const _PostponeSheet({
  required final String title,
  required final DateTime initial,
  required final DateTime first,
}) extends StatefulWidget {
  @override
  State<_PostponeSheet> createState() => _PostponeSheetState();
}

class _PostponeSheetState() extends State<_PostponeSheet> {
  late DateTime _due = widget.initial;

  @override
  Widget build(BuildContext context) => FormSheet(
    title: widget.title,
    submitLabel: 'Reporter',
    onSubmit: () => Navigator.of(context).pop(_due),
    children: [
      PickerField(
        label: 'Nouvelle échéance',
        value: dayText(_due),
        onPressed: () async {
          final picked = await pickDay(
            context,
            initial: _due,
            first: widget.first,
          );
          if (picked != null) setState(() => _due = picked);
        },
      ),
    ],
  );
}
