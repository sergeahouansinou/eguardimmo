import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/date_input.dart';
import '../models/planning_member.dart';

/// Feuille « Reporter N tâche(s) » : renvoie la nouvelle échéance saisie.
Future<DateTime?> showPostponeSheet(BuildContext context, int count) =>
    showPlancheSheet<DateTime>(
      context,
      builder: (_) => _PostponeSheet(count: count),
    );

class const _PostponeSheet({required final int count}) extends StatefulWidget {
  @override
  State<_PostponeSheet> createState() => _PostponeSheetState();
}

class _PostponeSheetState() extends State<_PostponeSheet> {
  final _date = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = DateInput.parse(_date.text);
    if (parsed == null) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final invalid = _tried && DateInput.parse(_date.text) == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle('Reporter ${widget.count} tâche(s)'),
        PlancheSheetBody(
          children: [
            PlancheFieldGroup(
              children: [
                PlancheField(
                  label: 'Nouvelle échéance',
                  required: true,
                  error: invalid
                      ? 'Saisissez une date valide (JJ/MM/AAAA).'
                      : null,
                  child: PlancheTextInput(
                    controller: _date,
                    hint: 'JJ/MM/AAAA',
                    invalid: invalid,
                    keyboardType: TextInputType.number,
                    inputFormatters: [DateSlashFormatter()],
                    semanticLabel: 'Nouvelle échéance',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: PlancheButton(label: 'Reporter', onPressed: _submit),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// Feuille « Assigner N tâche(s) à » : renvoie l'identifiant du compte choisi.
Future<String?> showAssignSheet(
  BuildContext context,
  int count,
  List<PlanningMember> members,
) => showPlancheSheet<String>(
  context,
  builder: (_) => _AssignSheet(count: count, members: members),
);

class const _AssignSheet({
  required final int count,
  required final List<PlanningMember> members,
}) extends StatefulWidget {
  @override
  State<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState() extends State<_AssignSheet> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle('Assigner ${widget.count} tâche(s) à'),
        for (var i = 0; i < widget.members.length; i++)
          PlancheRadioRow(
            title: widget.members[i].name,
            selected: _picked == widget.members[i].userId,
            divider: i > 0,
            onTap: () => setState(() => _picked = widget.members[i].userId),
          ),
        PlancheSheetBody(
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: PlancheButton(
                    label: 'Assigner',
                    onPressed: _picked == null
                        ? null
                        : () => Navigator.of(context).pop(_picked),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
