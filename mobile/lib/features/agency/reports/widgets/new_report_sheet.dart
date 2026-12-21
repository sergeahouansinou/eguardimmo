import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/report_commands.dart';
import '../models/report_enums.dart';
import '../models/report_periods.dart';
import '../models/reports_board.dart';
import '../services/reports_service.dart';
import '../viewmodels/new_report_viewmodel.dart';
import 'report_option_switches.dart';

/// Retourne `true` quand au moins un compte rendu a été créé. La feuille se
/// pose hors des providers de l'écran : le service lui est passé.
Future<bool?> showNewReportSheet(
  BuildContext context, {
  required ReportsService service,
  required String organization,
  required DateTime Function() now,
  ReportPeriod? period,
  String? mandantId,
}) => showAppSheet<bool>(
  context,
  builder: (_) => NewReportSheet(
    service: service,
    organization: organization,
    now: now,
    period: period ?? ReportPeriods.lastMonth(now()),
    mandantId: mandantId,
  ),
);

class const NewReportSheet({
  super.key,
  required final ReportsService service,
  required final String organization,
  required final DateTime Function() now,
  required final ReportPeriod period,
  final String? mandantId,
}) extends StatefulWidget {
  @override
  State<NewReportSheet> createState() => _NewReportSheetState();
}

class _NewReportSheetState() extends State<NewReportSheet> {
  late final NewReportViewModel _viewModel = NewReportViewModel(
    widget.service,
    widget.organization,
    widget.period,
    widget.now,
    preselectedMandantId: widget.mandantId,
  );
  String? _error;
  bool _created = false;

  @override
  void initState() {
    super.initState();
    unawaited(_viewModel.load());
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final count = _viewModel.selected.length;
    final generate = _viewModel.mode == CreationMode.generate;
    final confirmed = await confirmAction(
      context,
      title: generate
          ? 'Générer $count compte(s) rendu(s) ?'
          : 'Créer $count brouillon(s) ?',
      message: generate
          ? 'Les montants sont calculés et figés d’après les mouvements de ${_viewModel.period.label}. Rien n’est publié : le mandant ne voit encore rien.'
          : 'Les brouillons ne contiennent aucun montant : ils sont calculés à la génération.',
      confirmLabel: generate ? 'Générer' : 'Créer',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _created = true;
        if (_viewModel.outcomes.every((outcome) => !outcome.failed)) {
          Navigator.of(context).pop(true);
        } else {
          setState(() {});
        }
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) Navigator.of(context).pop(_created);
    },
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) =>
          _Body(viewModel: _viewModel, error: _error, onSubmit: _submit),
    ),
  );
}

class const _Body({
  required final NewReportViewModel viewModel,
  required final String? error,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = viewModel.today;
    final periods = [
      ...ReportPeriods.lastMonths(now),
      ...ReportPeriods.lastQuarters(now),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Nouveaux comptes rendus',
            style: theme.textTheme.titleLarge,
          ),
        ),
        Text('Période', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final period in periods)
              AppChoiceChip(
                label: period.label,
                selected: period == viewModel.period,
                onSelected: () => viewModel.selectPeriod(period),
              ),
          ],
        ),
        if (viewModel.periodError case final message?)
          InlineMessage(message: message),
        Text('Mandants à produire', style: theme.textTheme.labelLarge),
        _Mandants(viewModel: viewModel),
        Text('Contenu', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final section in ReportSection.values)
              AppChoiceChip(
                label: section.label,
                selected: viewModel.sections.contains(section),
                onSelected: () => viewModel.toggleSection(section),
              ),
          ],
        ),
        ReportOptionSwitches(
          options: viewModel.options,
          notify: viewModel.notify,
          onOptions: viewModel.setOptions,
          onNotify: viewModel.setNotify,
        ),
        Text('Création', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            AppChoiceChip(
              label: 'Générer directement',
              selected: viewModel.mode == CreationMode.generate,
              onSelected: () => viewModel.setMode(CreationMode.generate),
            ),
            AppChoiceChip(
              label: 'Brouillon seulement',
              selected: viewModel.mode == CreationMode.draft,
              onSelected: () => viewModel.setMode(CreationMode.draft),
            ),
          ],
        ),
        for (final outcome in viewModel.outcomes.where((o) => o.failed))
          InlineMessage(
            message:
                '${_mandantName(viewModel, outcome.mandantId)} : ${outcome.errorDetail ?? 'création refusée'}',
            tone: PillTone.warning,
          ),
        if (error case final message?) InlineMessage(message: message),
        AppButton(
          label: 'Créer',
          expanded: true,
          loading: viewModel.busy,
          onPressed: viewModel.canSubmit ? onSubmit : null,
        ),
        Text(
          'Rien n’est publié à cette étape.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      ],
    );
  }

  static String _mandantName(NewReportViewModel viewModel, String id) {
    final board = viewModel.state.dataOrNull;
    if (board == null) return 'Mandant';
    for (final row in board.rows) {
      if (row.mandantId == id) return row.mandantName;
    }
    return 'Mandant';
  }
}

class const _Mandants({required final NewReportViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = viewModel.state;
    final board = state.dataOrNull;
    if (board == null) {
      return switch (state) {
        Failed<ReportsBoard>(:final message) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            InlineMessage(message: message),
            AppButton(
              label: 'Réessayer',
              style: AppButtonStyle.outline,
              onPressed: viewModel.load,
            ),
          ],
        ),
        _ => const LinearProgressIndicator(),
      };
    }
    final rows = board.toProduce;
    if (rows.isEmpty) {
      return Text(
        'Aucun mandant sans compte rendu sur cette période.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Column(
      children: [
        for (final row in rows)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: viewModel.selected.contains(row.mandantId),
            onChanged: (_) => viewModel.toggleMandant(row.mandantId),
            title: Text(row.mandantName),
            subtitle: Text(
              '${row.unitCount} lot${row.unitCount > 1 ? 's' : ''}',
            ),
          ),
      ],
    );
  }
}
