import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../shared/planche/planche.dart';
import '../models/planning_member.dart';
import 'planche_pickers.dart';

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
  DateTime? _date;
  bool _tried = false;

  void _submit() {
    if (_date == null) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(_date);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle('Reporter ${widget.count} tâche(s)'),
        PlancheSheetBody(
          children: [
            PlancheFieldGroup(
              children: [
                PlancheDateField(
                  label: 'Nouvelle échéance',
                  required: true,
                  value: _date,
                  error: _tried && _date == null ? 'Date requise' : null,
                  onChanged: (date) => setState(() => _date = date),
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
  pinnedHeader: true,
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
  final _search = TextEditingController();
  String? _picked;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final terms = ListDisplaySpec.fold(_search.text.trim());
    final shown = [
      for (final member in widget.members)
        if (ListDisplaySpec.fold(member.name).contains(terms)) member,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle('Assigner ${widget.count} tâche(s) à'),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: PlancheSearchField(
            controller: _search,
            hint: 'Rechercher un membre…',
            semanticLabel: 'Rechercher un membre',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (var i = 0; i < shown.length; i++)
                  PlancheRadioRow(
                    title: shown[i].name,
                    selected: _picked == shown[i].userId,
                    divider: i > 0,
                    onTap: () => setState(() => _picked = shown[i].userId),
                  ),
              ],
            ),
          ),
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
