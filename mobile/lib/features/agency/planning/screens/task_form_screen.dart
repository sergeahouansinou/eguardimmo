import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/planning_drafts.dart';
import '../models/planning_enums.dart';
import '../models/planning_lookups.dart';
import '../models/planning_task.dart';
import '../viewmodels/task_form_viewmodel.dart';
import '../widgets/picker_fields.dart';
import '../widgets/place_fields.dart';

class const TaskFormScreen({super.key, final PlanningTask? initial})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskFormViewModel>();
    return SubPageScaffold(
      title: initial == null ? 'Nouvelle tâche' : 'Modifier la tâche',
      fallbackRoute: RouteName.agencyTasks,
      body: AsyncBody<PlanningLookups>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, lookups) =>
            _TaskForm(initial: initial, lookups: lookups),
      ),
    );
  }
}

class const _TaskForm({
  required final PlanningTask? initial,
  required final PlanningLookups lookups,
}) extends StatefulWidget {
  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState() extends State<_TaskForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _remind = TextEditingController(
    text: widget.initial?.remindDaysBefore?.toString(),
  );
  late DateTime _due = widget.initial?.dueOn ?? _today();
  late TaskPriority _priority = widget.initial?.priority ?? TaskPriority.normal;
  late String? _assignee = widget.initial == null
      ? widget.lookups.self?.userId
      : widget.initial!.assigneeUserId;
  late String? _propertyId = widget.initial?.propertyId;
  late String? _unitId = widget.initial?.unitId;
  Map<String, List<String>> _server = const {};
  String? _error;

  DateTime _today() {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _remind.dispose();
    super.dispose();
  }

  String? _titleError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Le titre est obligatoire.';
    if (text.length > 120) return '120 caractères au plus.';
    if (text.contains('<') || text.contains('>')) {
      return 'Les caractères < et > sont interdits.';
    }
    return _server['title']?.first;
  }

  String? _remindError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return _server['remind_days_before']?.first;
    final days = int.tryParse(text);
    if (days == null || days < 0 || days > 90) {
      return 'Le rappel est un nombre entier de jours entre 0 et 90.';
    }
    return _server['remind_days_before']?.first;
  }

  TaskDraft _draft() {
    final initial = widget.initial;
    final samePlace =
        initial != null &&
        initial.propertyId == _propertyId &&
        initial.unitId == _unitId;
    return TaskDraft(
      title: _title.text.trim(),
      dueOn: _due,
      priority: _priority,
      assigneeUserId: _assignee,
      remindDaysBefore: int.tryParse(_remind.text.trim()),
      propertyId: _propertyId,
      unitId: _unitId,
      leaseId: samePlace ? initial.leaseId : null,
    );
  }

  Future<void> _submit(TaskFormViewModel viewModel) async {
    setState(() {
      _server = const {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    final result = await viewModel.save(_draft());
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.initial == null ? 'Tâche créée.' : 'Tâche enregistrée.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _error = message;
          _server = fieldErrors;
        });
        _form.currentState!.validate();
      case WriteIgnored():
        break;
    }
  }

  Future<void> _pickAssignee() async {
    final chosen = await showChoiceSheet<String>(
      context,
      title: 'Responsable',
      selected: _assignee,
      options: [
        const ChoiceOption(value: null, label: 'Personne'),
        for (final member in widget.lookups.assignable)
          ChoiceOption(
            value: member.userId,
            label: member.isSelf ? 'Moi (${member.name})' : member.name,
          ),
      ],
    );
    if (chosen != null) setState(() => _assignee = chosen.value);
  }

  String get _assigneeLabel {
    final member = widget.lookups.byUser(_assignee);
    if (_assignee == null) return 'Personne';
    if (member == null) return 'Ancien membre (inactif)';
    return member.isSelf ? 'Moi (${member.name})' : member.name;
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskFormViewModel>();
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    label: 'Titre',
                    placeholder: 'Ex. Relever les compteurs',
                    controller: _title,
                    validator: _titleError,
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PickerField(
                    label: 'Échéance',
                    value: dayText(_due),
                    onPressed: () async {
                      final picked = await pickDay(context, initial: _due);
                      if (picked != null) setState(() => _due = picked);
                    },
                  ),
                  ServerFieldError(errors: _server, field: 'due_on'),
                  const SizedBox(height: AppSpacing.lg),
                  PickerField(
                    label: 'Responsable',
                    value: _assigneeLabel,
                    onPressed: _pickAssignee,
                  ),
                  ServerFieldError(errors: _server, field: 'assignee_user_id'),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Priorité', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  ChoiceWrap(
                    children: [
                      for (final priority in TaskPriority.values)
                        AppChoiceChip(
                          label: priority.label,
                          selected: priority == _priority,
                          onSelected: () =>
                              setState(() => _priority = priority),
                        ),
                    ],
                  ),
                  ServerFieldError(errors: _server, field: 'priority'),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Rappel (jours avant, facultatif)',
                    placeholder: 'Ex. 2',
                    controller: _remind,
                    validator: _remindError,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PlaceFields(
                    properties: widget.lookups.properties,
                    propertyId: _propertyId,
                    unitId: _unitId,
                    loadUnits: viewModel.unitsOf,
                    errors: _server,
                    onChanged: (property, unit) => setState(() {
                      _propertyId = property;
                      _unitId = unit;
                    }),
                  ),
                  if (_error case final message?) ...[
                    const SizedBox(height: AppSpacing.lg),
                    InlineMessage(message: message),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.sm,
            AppSpacing.screenGutter,
            AppSpacing.sm,
          ),
          child: AppButton(
            label: widget.initial == null ? 'Créer la tâche' : 'Enregistrer',
            expanded: true,
            loading: viewModel.busy,
            onPressed: () => _submit(viewModel),
          ),
        ),
      ],
    );
  }
}
