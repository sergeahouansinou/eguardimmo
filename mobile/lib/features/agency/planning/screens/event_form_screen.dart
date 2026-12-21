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
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/planning_drafts.dart';
import '../models/planning_enums.dart';
import '../models/planning_event.dart';
import '../models/planning_lookups.dart';
import '../models/planning_parts.dart';
import '../viewmodels/event_form_viewmodel.dart';
import '../widgets/attendee_picker.dart';
import '../widgets/picker_fields.dart';
import '../widgets/place_fields.dart';
import '../widgets/planning_links.dart';

class const EventFormScreen({super.key, final PlanningEvent? initial})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EventFormViewModel>();
    return SubPageScaffold(
      title: initial == null ? 'Nouvel événement' : 'Modifier l’événement',
      fallbackRoute: RouteName.agencyPlanningHome,
      body: AsyncBody<PlanningLookups>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, lookups) =>
            _EventForm(initial: initial, lookups: lookups),
      ),
    );
  }
}

class const _EventForm({
  required final PlanningEvent? initial,
  required final PlanningLookups lookups,
}) extends StatefulWidget {
  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState() extends State<_EventForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _notes = TextEditingController(text: widget.initial?.notes);
  late EventKind _kind = widget.initial?.kind ?? EventKind.appointment;
  late DateTime _date = widget.initial?.startsOn ?? _today();
  late bool _allDay = widget.initial?.allDay ?? false;
  late String? _time = widget.initial == null
      ? '09:00'
      : widget.initial!.startTime;
  late Recurrence _recurrence = widget.initial?.recurrence ?? Recurrence.none;
  late DateTime? _until = widget.initial?.recurrenceUntil;
  late int? _reminder = widget.initial?.reminderOffsetMinutes;
  late String? _propertyId = widget.initial?.propertyId;
  late String? _unitId = widget.initial?.unitId;
  late List<EventAttendee> _attendees = [...?widget.initial?.attendees];
  Map<String, List<String>> _server = const {};
  String? _error;

  DateTime _today() {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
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

  String? _notesError(String? value) {
    final text = value ?? '';
    if (text.length > 1000) return '1 000 caractères au plus.';
    if (text.contains('<') || text.contains('>')) {
      return 'Les caractères < et > sont interdits.';
    }
    return _server['notes']?.first;
  }

  EventDraft _draft() {
    final initial = widget.initial;
    final samePlace =
        initial != null &&
        initial.propertyId == _propertyId &&
        initial.unitId == _unitId;
    return EventDraft(
      kind: _kind,
      title: _title.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      startsOn: _date,
      startTime: _allDay ? null : _time,
      recurrence: _recurrence,
      recurrenceUntil: _recurrence == Recurrence.none ? null : _until,
      reminderOffsetMinutes: _reminder,
      propertyId: _propertyId,
      unitId: _unitId,
      leaseId: samePlace ? initial.leaseId : null,
      attendees: _attendees,
    );
  }

  Future<void> _submit(EventFormViewModel viewModel) async {
    setState(() {
      _server = const {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    if (!_allDay && _time == null) {
      setState(() => _error = 'Choisissez une heure ou « Toute la journée ».');
      return;
    }
    final result = await viewModel.save(_draft());
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.initial == null
                  ? 'Événement créé.'
                  : 'Événement enregistré.',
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

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EventFormViewModel>();
    final theme = Theme.of(context);
    final recurring =
        widget.initial != null &&
        (widget.initial!.isRecurring || _recurrence != Recurrence.none);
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
                  if (recurring) ...[
                    const InlineMessage(
                      tone: PillTone.info,
                      message: 'Cet événement se répète : la modification s’applique à toute la série.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Text('Type', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  ChoiceWrap(
                    children: [
                      for (final kind in EventKind.values)
                        AppChoiceChip(
                          label: kind.label,
                          selected: kind == _kind,
                          onSelected: () => setState(() => _kind = kind),
                        ),
                    ],
                  ),
                  ServerFieldError(errors: _server, field: 'kind'),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Titre',
                    placeholder: 'Ex. Visite de contrôle',
                    controller: _title,
                    validator: _titleError,
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PickerField(
                    label: 'Date',
                    value: dayText(_date),
                    onPressed: () async {
                      final picked = await pickDay(context, initial: _date);
                      if (picked != null) setState(() => _date = picked);
                    },
                  ),
                  ServerFieldError(errors: _server, field: 'starts_on'),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Horaire', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  ChoiceWrap(
                    children: [
                      AppChoiceChip(
                        label: 'Toute la journée',
                        selected: _allDay,
                        onSelected: () => setState(() => _allDay = !_allDay),
                      ),
                      if (!_allDay)
                        AppButton(
                          label: _time == null ? 'Choisir l’heure' : 'À $_time',
                          style: AppButtonStyle.outline,
                          onPressed: () async {
                            final picked = await pickTime(
                              context,
                              initial: _time,
                            );
                            if (picked != null) setState(() => _time = picked);
                          },
                        ),
                    ],
                  ),
                  ServerFieldError(errors: _server, field: 'start_time'),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Récurrence', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  ChoiceWrap(
                    children: [
                      for (final recurrence in Recurrence.values)
                        AppChoiceChip(
                          label: recurrence.label,
                          selected: recurrence == _recurrence,
                          onSelected: () => setState(() {
                            _recurrence = recurrence;
                            if (recurrence == Recurrence.none) _until = null;
                          }),
                        ),
                    ],
                  ),
                  ServerFieldError(errors: _server, field: 'recurrence'),
                  if (_recurrence != Recurrence.none) ...[
                    const SizedBox(height: AppSpacing.lg),
                    PickerField(
                      label: 'Jusqu’au (facultatif)',
                      value: _until == null ? 'Sans fin' : dayText(_until!),
                      onPressed: () async {
                        final picked = await pickDay(
                          context,
                          initial: _until ?? _date,
                          first: _date,
                        );
                        if (picked != null) setState(() => _until = picked);
                      },
                      onClear: _until == null
                          ? null
                          : () => setState(() => _until = null),
                    ),
                  ],
                  ServerFieldError(errors: _server, field: 'recurrence_until'),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Rappel', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  ChoiceWrap(
                    children: [
                      for (final minutes in const [null, 60, 1440])
                        AppChoiceChip(
                          label: reminderLabel(minutes),
                          selected: minutes == _reminder,
                          onSelected: () => setState(() => _reminder = minutes),
                        ),
                    ],
                  ),
                  ServerFieldError(
                    errors: _server,
                    field: 'reminder_offset_minutes',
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
                  const SizedBox(height: AppSpacing.lg),
                  AttendeePicker(
                    attendees: _attendees,
                    lookups: widget.lookups,
                    contactNames: viewModel.contactNames,
                    search: viewModel.searchContacts,
                    errors: _server,
                    onContact: viewModel.rememberContact,
                    onChanged: (next) => setState(() => _attendees = next),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Notes (facultatif)',
                    placeholder: 'Précisions utiles',
                    controller: _notes,
                    validator: _notesError,
                    maxLines: 4,
                    maxLength: 1000,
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
        _Footer(
          label: widget.initial == null ? 'Créer l’événement' : 'Enregistrer',
          busy: viewModel.busy,
          onPressed: () => _submit(viewModel),
        ),
      ],
    );
  }
}

class const _Footer({
  required final String label,
  required final bool busy,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenGutter,
      AppSpacing.sm,
      AppSpacing.screenGutter,
      AppSpacing.sm,
    ),
    child: AppButton(
      label: label,
      expanded: true,
      loading: busy,
      onPressed: onPressed,
    ),
  );
}
