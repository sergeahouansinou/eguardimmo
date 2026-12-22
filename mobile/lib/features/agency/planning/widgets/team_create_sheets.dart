import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../shared/planche/planche.dart';
import '../models/date_input.dart';
import '../models/team_assignment.dart';
import '../models/team_enums.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import '../viewmodels/team_forms_viewmodel.dart';
import 'team_sheet_frame.dart';

Future<bool?> showAssignmentSheet(
  BuildContext context,
  TeamLookups lookups,
  Future<WriteResult> Function(AssignmentDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  builder: (_) => _AssignmentSheet(lookups: lookups, submit: submit),
);

Future<bool?> showServiceSheet(
  BuildContext context,
  Future<WriteResult> Function(ServiceDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  builder: (_) => _ServiceSheet(submit: submit),
);

Future<bool?> showUnavailabilitySheet(
  BuildContext context,
  TeamLookups lookups,
  Future<WriteResult> Function(UnavailabilityDraft draft) submit,
) => showPlancheSheet<bool>(
  context,
  builder: (_) => _UnavailabilitySheet(lookups: lookups, submit: submit),
);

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
  final _date = TextEditingController();
  final _notes = TextEditingController();
  int? _service;
  int? _who;

  @override
  void dispose() {
    _date.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _valid =>
      _service != null && _who != null && DateInput.parse(_date.text) != null;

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
          onDate: DateInput.parse(_date.text)!,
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
        TeamChipsField(
          label: 'Service',
          required: true,
          options: [for (final s in widget.lookups.publishedServices) s.name],
          selected: _service,
          error: tried && _service == null ? 'Service requis' : null,
          onSelected: (i) => setState(() => _service = i),
        ),
        TeamChipsField(
          label: 'Collaborateur',
          required: true,
          options: [for (final m in widget.lookups.collaborators) m.name],
          selected: _who,
          error: tried && _who == null ? 'Collaborateur requis' : null,
          onSelected: (i) => setState(() => _who = i),
        ),
        PlancheField(
          label: 'Date',
          required: true,
          error: tried && DateInput.parse(_date.text) == null
              ? 'Date requise (JJ/MM/AAAA)'
              : null,
          child: PlancheTextInput(
            controller: _date,
            hint: 'JJ/MM/AAAA',
            keyboardType: TextInputType.number,
            inputFormatters: [DateSlashFormatter()],
            invalid: tried && DateInput.parse(_date.text) == null,
            semanticLabel: 'Date',
            onChanged: (_) => setState(() {}),
          ),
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
  final _from = TextEditingController();
  final _to = TextEditingController();
  int _type = 0;

  @override
  void dispose() {
    _name.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      TimeInput.isValid(_from.text) &&
      TimeInput.isValid(_to.text);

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
          startTime: _from.text.trim(),
          endTime: _to.text.trim(),
        ),
      ),
    );
  }

  Widget _time(String label, TextEditingController controller) => PlancheField(
    label: label,
    required: true,
    error: tried && !TimeInput.isValid(controller.text)
        ? 'Heure requise (HH:MM)'
        : null,
    child: PlancheTextInput(
      controller: controller,
      hint: 'HH:MM',
      keyboardType: TextInputType.number,
      inputFormatters: [TimeColonFormatter()],
      invalid: tried && !TimeInput.isValid(controller.text),
      semanticLabel: label,
      onChanged: (_) => setState(() {}),
    ),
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
        TeamChipsField(
          label: 'Type',
          options: [for (final type in ServiceType.values) type.label],
          selected: _type,
          onSelected: (i) => setState(() => _type = i),
        ),
        _time('Heure de début', _from),
        _time('Heure de fin', _to),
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
  final _start = TextEditingController();
  final _end = TextEditingController();
  final _reason = TextEditingController();
  int? _who;
  int _type = 0;

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _startOk => DateInput.parse(_start.text) != null;

  bool get _endOk {
    final end = DateInput.parse(_end.text);
    final start = DateInput.parse(_start.text);
    return end != null && start != null && !end.isBefore(start);
  }

  Future<WriteResult> _send() {
    if (_who == null || !_startOk || !_endOk) {
      setState(() => tried = true);
      return Future.value(const WriteIgnored());
    }
    final reason = _reason.text.trim();
    return run(
      () => widget.submit(
        UnavailabilityDraft(
          userId: widget.lookups.collaborators[_who!].userId!,
          type: UnavailabilityType.values[_type],
          startOn: DateInput.parse(_start.text)!,
          endOn: DateInput.parse(_end.text)!,
          reason: reason.isEmpty ? null : reason,
        ),
      ),
    );
  }

  Widget _date(
    String label,
    TextEditingController controller,
    bool ok,
    String error,
  ) => PlancheField(
    label: label,
    required: true,
    error: tried && !ok ? error : null,
    child: PlancheTextInput(
      controller: controller,
      hint: 'JJ/MM/AAAA',
      keyboardType: TextInputType.number,
      inputFormatters: [DateSlashFormatter()],
      invalid: tried && !ok,
      semanticLabel: label,
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return TeamSheetFrame(
      title: 'Nouvelle indisponibilité',
      failure: failure,
      onSubmit: _send,
      fields: [
        TeamChipsField(
          label: 'Collaborateur',
          required: true,
          options: [for (final m in widget.lookups.collaborators) m.name],
          selected: _who,
          error: tried && _who == null ? 'Collaborateur requis' : null,
          onSelected: (i) => setState(() => _who = i),
        ),
        TeamChipsField(
          label: 'Type',
          options: [for (final type in UnavailabilityType.values) type.label],
          selected: _type,
          onSelected: (i) => setState(() => _type = i),
        ),
        _date('Date de début', _start, _startOk, 'Date requise (JJ/MM/AAAA)'),
        _date(
          'Date de fin',
          _end,
          _endOk,
          'Date de fin requise, postérieure au début',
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
