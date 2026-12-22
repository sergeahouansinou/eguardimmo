import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../../models/intervention_detail.dart';
import '../../planning/models/date_input.dart';
import '../../shared/planche/planche.dart';
import '../models/request_enums.dart';
import 'request_sheet_frame.dart';

Future<bool?> showQualifySheet(
  BuildContext context,
  Future<WriteResult> Function(QualifyCommand command) submit,
) => showPlancheSheet<bool>(context, builder: (_) => _QualifySheet(submit));

Future<bool?> showDeclineSheet(
  BuildContext context,
  Future<WriteResult> Function(DeclineCommand command) submit,
) => showPlancheSheet<bool>(context, builder: (_) => _DeclineSheet(submit));

class const _QualifySheet(
  final Future<WriteResult> Function(QualifyCommand command) submit,
) extends StatefulWidget {
  @override
  State<_QualifySheet> createState() => _QualifySheetState();
}

class _QualifySheetState() extends State<_QualifySheet> {
  static const _missing = 'Choisissez une priorité et une responsabilité.';
  final _due = TextEditingController();
  InterventionPriority? _priority;
  Responsibility? _responsibility;
  String? _failure;
  bool _tried = false;

  @override
  void dispose() {
    _due.dispose();
    super.dispose();
  }

  bool get _dueValid =>
      _due.text.trim().isEmpty || DateInput.parse(_due.text) != null;

  Future<WriteResult> _send() async {
    final priority = _priority;
    final responsibility = _responsibility;
    if (priority == null || responsibility == null || !_dueValid) {
      setState(() => _tried = true);
      return const WriteIgnored();
    }
    setState(() => _failure = null);
    final result = await widget.submit(
      QualifyCommand(
        priority: priority,
        responsibility: responsibility,
        dueOn: DateInput.parse(_due.text),
      ),
    );
    if (mounted && result is WriteRefused) {
      setState(() => _failure = result.message);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final incomplete = _tried && (_priority == null || _responsibility == null);
    return RequestSheetFrame(
      title: 'Qualifier la demande',
      confirmLabel: 'Qualifier',
      onSubmit: _send,
      message: _failure ?? (incomplete ? _missing : null),
      fields: [
        PlancheField(
          label: 'Priorité',
          required: true,
          stacked: true,
          child: PlancheSegments<InterventionPriority>(
            semanticLabel: 'Priorité',
            selected: _priority,
            onSelected: (value) => setState(() => _priority = value),
            options: [
              for (final priority in InterventionPriority.values)
                (priority, priority.label),
            ],
          ),
        ),
        PlancheField(
          label: 'Responsabilité',
          required: true,
          stacked: true,
          child: PlancheChipRow(
            wrap: true,
            chips: [
              for (final responsibility in RequestResponsibilityView.display)
                PlancheChip(
                  label: responsibility.label,
                  selected: responsibility == _responsibility,
                  onTap: () => setState(() => _responsibility = responsibility),
                ),
            ],
          ),
        ),
        PlancheField(
          label: 'Échéance',
          error: _tried && !_dueValid
              ? 'Date invalide, format jj/mm/aaaa.'
              : null,
          child: PlancheTextInput(
            controller: _due,
            hint: 'jj/mm/aaaa',
            semanticLabel: 'Échéance',
            keyboardType: TextInputType.number,
            inputFormatters: [DateSlashFormatter()],
            invalid: _tried && !_dueValid,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }
}

class const _DeclineSheet(
  final Future<WriteResult> Function(DeclineCommand command) submit,
) extends StatefulWidget {
  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState() extends State<_DeclineSheet> {
  static const _missing =
      'Le motif et l’explication (3 caractères minimum) sont requis.';
  final _note = TextEditingController();
  DeclineReason? _reason;
  String? _failure;
  bool _tried = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _noteValid => _note.text.trim().length >= 3;

  Future<WriteResult> _send() async {
    final reason = _reason;
    if (reason == null || !_noteValid) {
      setState(() => _tried = true);
      return const WriteIgnored();
    }
    setState(() => _failure = null);
    final result = await widget.submit(
      DeclineCommand(reason: reason, note: _note.text.trim()),
    );
    if (mounted && result is WriteRefused) {
      setState(() => _failure = result.message);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final incomplete = _tried && (_reason == null || !_noteValid);
    return RequestSheetFrame(
      title: 'Classer sans suite',
      confirmLabel: 'Classer',
      onSubmit: _send,
      message: _failure ?? (incomplete ? _missing : null),
      fields: [
        PlancheField(
          label: 'Motif',
          required: true,
          stacked: true,
          child: PlancheChipRow(
            wrap: true,
            chips: [
              for (final reason in DeclineReason.values)
                PlancheChip(
                  label: reason.requestLabel,
                  selected: reason == _reason,
                  onTap: () => setState(() => _reason = reason),
                ),
            ],
          ),
        ),
        PlancheField(
          label: 'Explication',
          required: true,
          stacked: true,
          child: PlancheTextInput(
            controller: _note,
            boxed: true,
            maxLines: 3,
            maxLength: 500,
            hint: 'Expliquez la décision au locataire',
            semanticLabel: 'Explication',
            invalid: _tried && !_noteValid,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }
}
