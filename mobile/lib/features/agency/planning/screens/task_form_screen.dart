import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/planche/planche.dart';
import '../models/date_input.dart';
import '../models/planning_drafts.dart';
import '../models/planning_enums.dart';
import '../models/planning_lookups.dart';
import '../models/planning_task.dart';
import '../models/task_dictation.dart';
import '../viewmodels/task_form_viewmodel.dart';
import '../widgets/dictation_sheet.dart';
import '../widgets/planning_body.dart';
import '../widgets/task_form_fields.dart';

class const TaskFormScreen({super.key, final PlanningTask? initial})
    extends StatefulWidget {
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

typedef _Snapshot = ({
  String title,
  String due,
  String remind,
  String? assignee,
  bool assigneeSet,
});

class _TaskFormScreenState() extends State<TaskFormScreen> {
  final _title = TextEditingController();
  final _due = TextEditingController();
  final _remind = TextEditingController();
  String? _assignee;
  bool _assigneeSet = false;
  String? _propertyId;
  bool _propertySet = false;
  bool _tried = false;
  String? _message;
  _Snapshot? _undo;
  String? _serverError;

  DateTime get _today {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _title.text = initial.title;
      _due.text = DateInput.format(initial.dueOn);
      _remind.text = initial.remindDaysBefore?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _due.dispose();
    _remind.dispose();
    super.dispose();
  }

  String? _assigneeOf(PlanningLookups lookups) {
    if (_assigneeSet) return _assignee;
    final initial = widget.initial;
    return initial == null ? lookups.self?.userId : initial.assigneeUserId;
  }

  String? get _propertyOf =>
      _propertySet ? _propertyId : widget.initial?.propertyId;

  String? get _titleError {
    final text = _title.text.trim();
    if (text.isEmpty) return 'Le titre est obligatoire.';
    if (text.contains('<') || text.contains('>')) {
      return 'Les caractères < et > sont interdits.';
    }
    return null;
  }

  bool get _dueInvalid => DateInput.parse(_due.text) == null;

  bool get _remindInvalid {
    final text = _remind.text.trim();
    if (text.isEmpty) return false;
    final days = int.tryParse(text);
    return days == null ||
        days < 0 ||
        days > 90 ||
        !RegExp(r'^\d+$').hasMatch(text);
  }

  void _apply(
    PlanningLookups lookups,
    String message, {
    String? title,
    DateTime? due,
    int? remind,
    String? assignee,
  }) {
    setState(() {
      _undo ??= (
        title: _title.text,
        due: _due.text,
        remind: _remind.text,
        assignee: _assigneeOf(lookups),
        assigneeSet: _assigneeSet,
      );
      if (title != null) _title.text = title;
      if (due != null) _due.text = DateInput.format(due);
      if (remind != null) _remind.text = '$remind';
      if (assignee != null) {
        _assignee = assignee;
        _assigneeSet = true;
      }
      _message = message;
    });
  }

  void _undoExpress() {
    final snapshot = _undo;
    if (snapshot == null) return;
    setState(() {
      _title.text = snapshot.title;
      _due.text = snapshot.due;
      _remind.text = snapshot.remind;
      _assignee = snapshot.assignee;
      _assigneeSet = snapshot.assigneeSet;
      _message = null;
      _undo = null;
    });
  }

  Future<void> _dictate(PlanningLookups lookups) async {
    final text = await showDictationSheet(context);
    if (text == null || !mounted) return;
    final result = TaskDictation.parse(
      text,
      today: _today,
      members: lookups.assignable,
    );
    _apply(
      lookups,
      result.dueOn == null ? 'Titre compris.' : 'Titre et échéance compris.',
      title: result.title.isEmpty ? text.trim() : result.title,
      due: result.dueOn,
      assignee: result.assigneeUserId,
    );
  }

  TaskDraft _draft(PlanningLookups lookups) {
    final initial = widget.initial;
    final propertyId = _propertyOf;
    final samePlace = initial != null && initial.propertyId == propertyId;
    return TaskDraft(
      title: _title.text.trim(),
      dueOn: DateInput.parse(_due.text)!,
      priority: initial?.priority ?? TaskPriority.normal,
      assigneeUserId: _assigneeOf(lookups),
      remindDaysBefore: int.tryParse(_remind.text.trim()),
      propertyId: propertyId,
      unitId: samePlace ? initial.unitId : null,
      leaseId: samePlace ? initial.leaseId : null,
    );
  }

  Future<void> _submit(
    TaskFormViewModel viewModel,
    PlanningLookups lookups,
  ) async {
    setState(() {
      _tried = true;
      _serverError = null;
    });
    if (_titleError != null || _dueInvalid || _remindInvalid) return;
    final result = await viewModel.save(_draft(lookups));
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(
          context,
          widget.initial == null
              ? 'Tâche créée avec succès'
              : 'Tâche enregistrée avec succès',
        );
        Navigator.of(context).pop(true);
      case WriteRefused(:final message):
        setState(() => _serverError = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskFormViewModel>();
    final lookups = viewModel.state.dataOrNull;
    final today = _today;
    final missing = _title.text.trim().isEmpty ? 1 : 0;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: widget.initial == null ? 'Nouvelle tâche' : 'Modifier la tâche',
      ),
      body: PlanningBody<PlanningLookups>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, lookups) => PlancheScroll(
          hasDock: true,
          children: [
            if (widget.initial == null)
              PlancheExpressBar(
                items: [
                  PlancheExpressItem(
                    icon: PlancheIcons.mic,
                    label: 'Dicter',
                    onTap: () => unawaited(_dictate(lookups)),
                  ),
                  PlancheExpressItem(
                    icon: PlancheIcons.time,
                    label: 'Demain',
                    onTap: () => _apply(
                      lookups,
                      'Échéance demain, rappel la veille.',
                      due: DateTime(today.year, today.month, today.day + 1),
                      remind: 1,
                    ),
                  ),
                  PlancheExpressItem(
                    icon: PlancheIcons.document,
                    label: 'Modèle',
                    onTap: () => _apply(
                      lookups,
                      'Modèle « Relevé de compteurs ».',
                      title: 'Relever les compteurs d’eau',
                      due: DateTime(today.year, today.month, today.day + 5),
                      remind: 2,
                    ),
                  ),
                ],
                message: _message,
                onUndo: _undoExpress,
              ),
            TaskFormSections(
              title: _title,
              due: _due,
              remind: _remind,
              titleError: _tried ? _titleError : null,
              dueInvalid: _tried && _dueInvalid,
              remindInvalid: _tried && _remindInvalid,
              serverError: _serverError,
              lookups: lookups,
              assignee: _assigneeOf(lookups),
              propertyId: _propertyOf,
              onChanged: () => setState(() {}),
              onAssignee: (value) => setState(() {
                _assignee = value;
                _assigneeSet = true;
              }),
              onProperty: (value) => setState(() {
                _propertyId = value;
                _propertySet = true;
              }),
            ),
          ],
        ),
      ),
      dock: lookups == null
          ? null
          : PlancheDock(
              lead: missing > 0
                  ? PlancheDockCounter(value: '$missing', label: 'champ requis')
                  : null,
              primary: PlancheDockButton.primary(
                label: widget.initial == null
                    ? 'Créer la tâche'
                    : 'Enregistrer',
                loading: viewModel.busy,
                onPressed: () => unawaited(_submit(viewModel, lookups)),
              ),
            ),
    );
  }
}
