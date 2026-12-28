import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Checklist facultative d'un plan : éléments déjà ajoutés, chacun retirable,
/// puis la ligne d'ajout.
class const NewChecklistField({
  super.key,
  required final List<String> items,
  required final ValueChanged<String> onDraft,
  required final VoidCallback onAdd,
  required final ValueChanged<int> onRemove,
}) extends StatefulWidget {
  @override
  State<NewChecklistField> createState() => _NewChecklistFieldState();
}

class _NewChecklistFieldState() extends State<NewChecklistField> {
  final _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _add() {
    widget.onAdd();
    _draft.clear();
  }

  @override
  Widget build(BuildContext context) => PlancheField(
    label: 'Checklist (optionnel)',
    stacked: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.items[i],
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    color: PlancheColors.text,
                  ),
                ),
              ),
              Tooltip(
                message: 'Retirer ${widget.items[i]}',
                child: Semantics(
                  button: true,
                  label: 'Retirer ${widget.items[i]}',
                  excludeSemantics: true,
                  child: InkResponse(
                    onTap: () => widget.onRemove(i),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Icon(
                        PlancheIcons.minusCircle,
                        size: 20,
                        color: PlancheColors.error,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PlancheTextInput(
                controller: _draft,
                hint: 'Élément à vérifier',
                maxLength: 200,
                semanticLabel: 'Nouvel élément de checklist',
                textInputAction: TextInputAction.done,
                onChanged: widget.onDraft,
                onSubmitted: (_) => _add(),
              ),
            ),
            PlancheHeaderAction(
              icon: PlancheIcons.plus,
              tooltip: 'Ajouter à la checklist',
              accent: true,
              onPressed: _add,
            ),
          ],
        ),
      ],
    ),
  );
}
