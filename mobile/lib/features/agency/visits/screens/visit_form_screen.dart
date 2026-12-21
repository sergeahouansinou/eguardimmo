import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../forms/date_field.dart';
import '../../forms/field_errors.dart';
import '../../forms/form_page.dart';
import '../../forms/toggle_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../models/visit_draft.dart';
import '../models/visit_form_args.dart';
import '../models/visit_status.dart';
import '../viewmodels/guarded_writes.dart';
import '../viewmodels/visit_form_viewmodel.dart';
import '../widgets/time_field.dart';
import '../widgets/visit_form_fields.dart';

class const VisitFormScreen({super.key, required final VisitFormArgs args})
    extends StatefulWidget {
  @override
  State<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState() extends State<VisitFormScreen> {
  static const _shown = {
    'prospect_name',
    'prospect_phone',
    'prospect_email',
    'starts_on',
    'start_time',
    'notes',
    'property_id',
    'unit_id',
    'duration_minutes',
    'reminder_offset_minutes',
  };

  late final _name = TextEditingController(
    text: widget.args.event?.prospectName ?? widget.args.prefill?.prospectName,
  );
  late final _phone = TextEditingController(
    text: widget.args.event?.prospectPhone,
  );
  late final _email = TextEditingController(
    text: widget.args.event?.prospectEmail,
  );
  late final _notes = TextEditingController(
    text: widget.args.event?.notes ?? widget.args.prefill?.notes,
  );
  late DateTime? _day =
      widget.args.event?.startsOn ?? _dateOnly(context.read<AppClock>().now());
  late bool _allDay = widget.args.event?.allDay ?? false;
  late String? _time = widget.args.event?.startTime ?? '10:00';
  late int? _duration = widget.args.event == null
      ? 30
      : widget.args.event?.durationMinutes;
  late int? _reminder = widget.args.event?.reminderOffsetMinutes;
  late String? _propertyId = widget.args.event?.propertyId;
  late String? _propertyLabel = widget.args.detail?.propertyName;
  late String? _unitId = widget.args.event?.unitId;
  late String? _unitLabel = widget.args.detail?.place;
  late String? _unitReference = widget.args.detail?.unitReference;
  FieldErrors _errors = FieldErrors.none;
  String? _general;

  static DateTime _dateOnly(DateTime now) =>
      DateTime(now.year, now.month, now.day);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setProperty(PropertyOption? property) => setState(() {
    if (property?.id != _propertyId) {
      _unitId = null;
      _unitLabel = null;
      _unitReference = null;
    }
    _propertyId = property?.id;
    _propertyLabel = property?.name;
  });

  void _setUnit(UnitOption? unit) => setState(() {
    _unitId = unit?.id;
    _unitLabel = unit?.title;
    _unitReference = unit?.reference;
    if (unit != null) {
      _propertyId = unit.propertyId;
      _propertyLabel = unit.propertyName;
    }
  });

  String? _orNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _submit(VisitFormViewModel viewModel) async {
    final problems = VisitRules.check(
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      notes: _notes.text,
      day: _day,
    );
    final day = _day;
    if (problems.isNotEmpty || day == null) {
      setState(() {
        _errors = FieldErrors({
          for (final entry in problems.entries) entry.key: [entry.value],
        });
        _general = null;
      });
      return;
    }
    setState(() {
      _errors = FieldErrors.none;
      _general = null;
    });
    final draft = VisitDraft(
      prospectName: _name.text.trim(),
      prospectPhone: _orNull(_phone),
      prospectEmail: _orNull(_email),
      day: day,
      time: _allDay ? null : _time,
      durationMinutes: _allDay ? null : _duration,
      reminderMinutes: _reminder,
      propertyId: _propertyId,
      unitId: _unitId,
      placeLabel: _unitReference ?? _propertyLabel,
      notes: _notes.text,
    );
    final result = await viewModel.save(draft);
    if (!mounted) return;
    switch (result) {
      case Saved<VisitSaved>(:final value):
        final failure = value.leadFailure;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              failure == null
                  ? 'Visite enregistrée.'
                  : 'Visite enregistrée, mais la demande n’a pas pu être '
                        'marquée comme répondue : $failure',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      case SaveRefused<VisitSaved>(:final message, :final fieldErrors):
        final errors = FieldErrors(fieldErrors);
        setState(() {
          _errors = errors;
          _general = fieldErrors.isEmpty ? message : errors.unclaimed(_shown);
        });
      case SaveIgnored<VisitSaved>():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<VisitFormViewModel>();
    final lookup = context.read<LookupService>();
    return FormPage(
      title: viewModel.isEdit ? 'Modifier la visite' : 'Planifier une visite',
      fallbackRoute: RouteName.agencyVisitsHome,
      submitLabel: viewModel.isEdit ? 'Enregistrer' : 'Planifier',
      busy: viewModel.busy,
      error: _general,
      onSubmit: () => unawaited(_submit(viewModel)),
      children: [
        const FormGroupTitle('Prospect'),
        AppTextField(
          label: 'Nom',
          placeholder: 'Nom du prospect',
          controller: _name,
          maxLength: VisitDraft.nameMax,
          errorText: _errors.of('prospect_name'),
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
        ),
        AppTextField(
          label: 'Téléphone',
          placeholder: 'Numéro joignable',
          controller: _phone,
          maxLength: VisitDraft.phoneMax,
          keyboardType: TextInputType.phone,
          errorText: _errors.of('prospect_phone'),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'E-mail',
          placeholder: 'prenom@exemple.fr',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          errorText: _errors.of('prospect_email'),
          textInputAction: TextInputAction.next,
        ),
        const FormGroupTitle('Bien visité'),
        PlacePickers(
          lookup: lookup,
          organization: viewModel.organization,
          propertyId: _propertyId,
          propertyLabel: _propertyLabel,
          unitId: _unitId,
          unitLabel: _unitLabel,
          onProperty: _setProperty,
          onUnit: _setUnit,
          propertyError: _errors.of('property_id'),
          unitError: _errors.of('unit_id'),
        ),
        const FormGroupTitle('Date et heure'),
        DateField(
          label: 'Date',
          value: _day,
          errorText: _errors.of('starts_on'),
          onChanged: (day) => setState(() => _day = day),
        ),
        ToggleField(
          label: 'Journée entière',
          hint: 'Sans heure précise',
          value: _allDay,
          onChanged: (value) => setState(() => _allDay = value),
        ),
        if (!_allDay) ...[
          TimeField(
            label: 'Heure',
            value: _time,
            errorText: _errors.of('start_time'),
            onChanged: (time) => setState(() => _time = time),
          ),
          ChoiceGroup<int?>(
            label: 'Durée',
            options: [
              null,
              ...VisitChoices.durations,
              if (_duration != null &&
                  !VisitChoices.durations.contains(_duration))
                _duration,
            ],
            selected: _duration,
            labelOf: (minutes) => minutes == null
                ? 'Non précisée'
                : VisitChoices.duration(minutes),
            onChanged: (minutes) => setState(() => _duration = minutes),
          ),
        ],
        ChoiceGroup<int?>(
          label: 'Rappel',
          options: VisitChoices.reminders,
          selected: _reminder,
          labelOf: VisitChoices.reminder,
          onChanged: (minutes) => setState(() => _reminder = minutes),
        ),
        const FormGroupTitle('Notes'),
        AppTextField(
          label: 'Notes',
          placeholder: 'Précisions utiles pour la visite',
          controller: _notes,
          maxLines: 4,
          maxLength: VisitDraft.notesMax,
          keyboardType: TextInputType.multiline,
          errorText: _errors.of('notes'),
        ),
      ],
    );
  }
}
