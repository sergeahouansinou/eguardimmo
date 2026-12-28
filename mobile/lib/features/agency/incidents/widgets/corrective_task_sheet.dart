import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../forms/select_field.dart';
import '../../planning/models/planning_member.dart';
import '../../planning/widgets/planche_pickers.dart';
import '../../planning/widgets/team_sheet_frame.dart';
import '../../shared/planche/planche.dart';
import '../models/incident_drafts.dart';

/// Feuille « tâche corrective » : titre, échéance et responsable facultatif.
/// La tâche naît liée à l'incident (le serveur copie lot, bail et priorité).
Future<bool?> showCorrectiveTaskSheet(
  BuildContext context, {
  required String initialTitle,
  required DateTime initialDue,
  required Future<List<PlanningMember>> Function() loadMembers,
  required Future<WriteResult> Function(CorrectiveTaskDraft draft) submit,
}) => showPlancheSheet<bool>(
  context,
  pinnedHeader: true,
  builder: (_) => _CorrectiveTaskSheet(
    initialTitle: initialTitle,
    initialDue: initialDue,
    loadMembers: loadMembers,
    submit: submit,
  ),
);

class const _CorrectiveTaskSheet({
  required final String initialTitle,
  required final DateTime initialDue,
  required final Future<List<PlanningMember>> Function() loadMembers,
  required final Future<WriteResult> Function(CorrectiveTaskDraft draft) submit,
}) extends StatefulWidget {
  @override
  State<_CorrectiveTaskSheet> createState() => _CorrectiveTaskSheetState();
}

class _CorrectiveTaskSheetState() extends State<_CorrectiveTaskSheet> {
  late final _title = TextEditingController(text: widget.initialTitle);
  late DateTime _due = widget.initialDue;
  List<PlanningMember> _members = const [];
  String? _membersError;
  String? _assignee;
  String? _failure;
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final members = await widget.loadMembers();
      if (mounted) setState(() => _members = members);
    } on Exception {
      if (mounted) {
        setState(() => _membersError = 'Responsables indisponibles.');
      }
    }
  }

  bool get _titleValid => _title.text.trim().isNotEmpty;

  Future<WriteResult> _send() async {
    if (!_titleValid) {
      setState(() => _tried = true);
      return const WriteIgnored();
    }
    setState(() => _failure = null);
    final result = await widget.submit(
      CorrectiveTaskDraft(
        title: _title.text,
        dueOn: _due,
        assigneeUserId: _assignee,
      ),
    );
    if (mounted && result is WriteRefused) {
      setState(() => _failure = result.message);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return TeamSheetFrame(
      title: 'Créer une tâche corrective',
      failure: _failure,
      onSubmit: _send,
      fields: [
        PlancheField(
          label: 'Titre',
          required: true,
          error: _tried && !_titleValid ? 'Titre requis' : null,
          child: PlancheTextInput(
            controller: _title,
            hint: 'Ex. Remplacer le siphon',
            semanticLabel: 'Titre',
            maxLength: 120,
            invalid: _tried && !_titleValid,
            onChanged: (_) => setState(() {}),
          ),
        ),
        PlancheDateField(
          label: 'Échéance',
          required: true,
          value: _due,
          onChanged: (day) => setState(() => _due = day ?? _due),
        ),
        PlancheChoiceField<String?>(
          label: 'Responsable',
          searchFrom: 1,
          error: _membersError,
          value: _assignee,
          placeholder: 'Non assigné',
          onSelected: (value) => setState(() => _assignee = value),
          options: [
            const SelectOption(value: null, label: 'Non assigné'),
            for (final member in _members)
              SelectOption(value: member.userId, label: member.name),
          ],
        ),
      ],
    );
  }
}
