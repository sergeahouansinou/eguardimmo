import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../forms/select_field.dart';
import '../../shared/planche/planche.dart';
import '../models/team_assignment.dart';
import '../models/team_enums.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import '../viewmodels/team_forms_viewmodel.dart';
import 'planche_pickers.dart';
import 'team_sheet_frame.dart';

Future<bool?> showAssignmentSheet(
  BuildContext context,
  TeamLookups lookups,
  Future<WriteResult> Function(AssignmentDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  pinnedHeader: true,
  builder: (_) => _AssignmentSheet(lookups: lookups, submit: submit),
);

Future<bool?> showServiceSheet(
  BuildContext context,
  Future<WriteResult> Function(ServiceDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  pinnedHeader: true,
  builder: (_) => _ServiceSheet(submit: submit),
);

Future<bool?> showUnavailabilitySheet(
  BuildContext context,
  TeamLookups lookups,
  Future<WriteResult> Function(UnavailabilityDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  pinnedHeader: true,
  builder: (_) => _UnavailabilitySheet(lookups: lookups, submit: submit),
);

List<SelectOption<int>> _indexed(List<String> labels) => [
  for (var i = 0; i < labels.length; i++)
    SelectOption(value: i, label: labels[i]),
];

mixin _Failure<T extends StatefulWidget> on State<T> {
  String? failure;
  bool tried = false;

  Future<WriteResult> run(Future<WriteResult> Function() send) async {
    setState(() => failure = null);
    final result = await send();
    if (!mounted) return result;
    if (result is WriteRefused) setState(() => failure = result.message);
    return result;
  }
}

class const _AssignmentSheet({
  required final TeamLookups lookups,
  required final Future<WriteResult> Function(AssignmentDraft draft) submit,
}) extends StatefulWidget {
  @override
  State<_AssignmentSheet> createState() => _AssignmentSheetState();
}

class _AssignmentSheetState() extends State<_AssignmentSheet> with _Failure {
  DateTime? _date;
  final _notes = TextEditingController();
  int? _service;
  int? _who;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _valid => _service != null && _who != null && _date != null;

  Future<WriteResult> _send() {
    if (!_valid) {
      setState(() => tried = true);
      return Future.value(const WriteIgnored());
    }
    final notes = _notes.text.trim();
    return run(
      () => widget.submit(
        AssignmentDraft(
          serviceId: widget.lookups.publishedServices[_service!].id,
          userId: widget.lookups.collaborators[_who!].userId!,
          onDate: _date!,
          notes: notes.isEmpty ? null : notes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TeamSheetFrame(
      title: 'Nouvelle affectation',
      failure: failure,
      onSubmit: _send,
      fields: [
        PlancheChoiceField<int>(
          label: 'Service',
          required: true,
          options: _indexed([
            for (final s in widget.lookups.publishedServices) s.name,
          ]),
          value: _service,
          error: tried && _service == null ? 'Service requis' : null,
          onSelected: (i) => setState(() => _service = i),
        ),
        PlancheChoiceField<int>(
          label: 'Collaborateur',
          required: true,
          searchFrom: 1,
          options: _indexed([
            for (final m in widget.lookups.collaborators) m.name,
          ]),
          value: _who,
          error: tried && _who == null ? 'Collaborateur requis' : null,
          onSelected: (i) => setState(() => _who = i),
        ),
        PlancheDateField(
          label: 'Date',
          required: true,
          value: _date,
          error: tried && _date == null ? 'Date requise' : null,
          onChanged: (date) => setState(() => _date = date),
        ),
        PlancheField(
          label: 'Notes',
          child: PlancheTextInput(
            controller: _notes,
            hint: 'Notes supplémentaires…',
            maxLength: 500,
            semanticLabel: 'Notes',
          ),
        ),
      ],
    );
  }
}

class const _ServiceSheet({
  required final Future<WriteResult> Function(ServiceDraft draft) submit,
}) extends StatefulWidget {
  @override
  State<_ServiceSheet> createState() => _ServiceSheetState();
}

class _ServiceSheetState() extends State<_ServiceSheet> with _Failure {
  final _name = TextEditingController();
  TimeOfDay? _from;
  TimeOfDay? _to;
  int _type = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty && _from != null && _to != null;

  Future<WriteResult> _send() {
    if (!_valid) {
      setState(() => tried = true);
      return Future.value(const WriteIgnored());
    }
    return run(
      () => widget.submit(
        ServiceDraft(
          name: _name.text.trim(),
          type: ServiceType.values[_type],
          startTime: PlancheTimeField.format(_from!),
          endTime: PlancheTimeField.format(_to!),
        ),
      ),
    );
  }

  Widget _time(
    String label,
    TimeOfDay? value,
    TimeOfDay initial,
    ValueChanged<TimeOfDay> onChanged,
  ) => PlancheTimeField(
    label: label,
    required: true,
    value: value,
    initial: initial,
    error: tried && value == null ? 'Heure requise' : null,
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    return TeamSheetFrame(
      title: 'Nouveau service',
      failure: failure,
      onSubmit: _send,
      fields: [
        PlancheField(
          label: 'Nom du service',
          required: true,
          error: tried && _name.text.trim().isEmpty ? 'Nom requis' : null,
          child: PlancheTextInput(
            controller: _name,
            hint: 'Ex. Service du matin',
            maxLength: 120,
            invalid: tried && _name.text.trim().isEmpty,
            semanticLabel: 'Nom du service',
            onChanged: (_) => setState(() {}),
          ),
        ),
        PlancheChoiceField<int>(
          label: 'Type',
          options: _indexed([
            for (final type in ServiceType.values) type.label,
          ]),
          value: _type,
          onSelected: (i) => setState(() => _type = i),
        ),
        _time(
          'Heure de début',
          _from,
          const TimeOfDay(hour: 8, minute: 0),
          (time) => setState(() => _from = time),
        ),
        _time(
          'Heure de fin',
          _to,
          const TimeOfDay(hour: 17, minute: 0),
          (time) => setState(() => _to = time),
        ),
      ],
    );
  }
}

class const _UnavailabilitySheet({
  required final TeamLookups lookups,
  required final Future<WriteResult> Function(UnavailabilityDraft draft) submit,
}) extends StatefulWidget {
  @override
  State<_UnavailabilitySheet> createState() => _UnavailabilitySheetState();
}

class _UnavailabilitySheetState()
    extends State<_UnavailabilitySheet>
    with _Failure {
  DateTime? _start;
  DateTime? _end;
  final _reason = TextEditingController();
  int? _who;
  int _type = 0;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _endOk => _end != null && _start != null && !_end!.isBefore(_start!);

  Future<WriteResult> _send() {
    if (_who == null || _start == null || !_endOk) {
      setState(() => tried = true);
      return Future.value(const WriteIgnored());
    }
    final reason = _reason.text.trim();
    return run(
      () => widget.submit(
        UnavailabilityDraft(
          userId: widget.lookups.collaborators[_who!].userId!,
          type: UnavailabilityType.values[_type],
          startOn: _start!,
          endOn: _end!,
          reason: reason.isEmpty ? null : reason,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TeamSheetFrame(
      title: 'Nouvelle indisponibilité',
      failure: failure,
      onSubmit: _send,
      fields: [
        PlancheChoiceField<int>(
          label: 'Collaborateur',
          required: true,
          searchFrom: 1,
          options: _indexed([
            for (final m in widget.lookups.collaborators) m.name,
          ]),
          value: _who,
          error: tried && _who == null ? 'Collaborateur requis' : null,
          onSelected: (i) => setState(() => _who = i),
        ),
        PlancheChoiceField<int>(
          label: 'Type',
          options: _indexed([
            for (final type in UnavailabilityType.values) type.label,
          ]),
          value: _type,
          onSelected: (i) => setState(() => _type = i),
        ),
        PlancheDateField(
          label: 'Date de début',
          required: true,
          value: _start,
          error: tried && _start == null ? 'Date requise' : null,
          onChanged: (date) => setState(() => _start = date),
        ),
        PlancheDateField(
          label: 'Date de fin',
          required: true,
          value: _end,
          firstDate: _start,
          error: tried && !_endOk
              ? 'Date de fin requise, postérieure au début'
              : null,
          onChanged: (date) => setState(() => _end = date),
        ),
        PlancheField(
          label: 'Motif',
          child: PlancheTextInput(
            controller: _reason,
            hint: 'Raison de l’indisponibilité…',
            maxLength: 500,
            semanticLabel: 'Motif',
          ),
        ),
      ],
    );
  }
}
